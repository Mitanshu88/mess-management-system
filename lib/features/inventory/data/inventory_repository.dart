import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../finance/data/accounting_repository.dart';
import '../domain/inventory_models.dart';

class InventoryRepository {
  InventoryRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
    AccountingRepository? accountingRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _accounting = accountingRepository ?? AccountingRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;
  final AccountingRepository _accounting;

  static const _uuid = Uuid();

  /// Deducts [requiredQtyScaled] using FIFO from eligible AVAILABLE, non-expired batches.
  /// Must be called inside an active DB transaction.
  Future<List<({String batchId, int qtyScaled, int unitCostPaise})>>
      deductFifoStockInTx({
    required String inventoryItemId,
    required String locationId,
    required int requiredQtyScaled,
    required String movementType,
    required String sourceType,
    required String sourceId,
    required String actorUserId,
    String? operationalDate,
  }) async {
    if (requiredQtyScaled <= 0) {
      throw ArgumentError('Deduction quantity must be positive.');
    }

    final today = operationalDate ?? DateUtilities.todayIstIsoDate();
    final now = DateTime.now().toUtc();

    final candidateBatches = await (_db.select(_db.inventoryBatches)
          ..where((b) =>
              b.inventoryItemId.equals(inventoryItemId) &
              b.locationId.equals(locationId) &
              b.batchStatus.equals('AVAILABLE') &
              b.remainingQtyScaled.isBiggerThanValue(0))
          ..orderBy([(b) => OrderingTerm.asc(b.receivedAt)]))
        .get();

    final eligible = candidateBatches
        .where(
          (b) => b.expiryDate == null || b.expiryDate!.compareTo(today) >= 0,
        )
        .toList();

    final totalAvailable =
        eligible.fold<int>(0, (sum, b) => sum + b.remainingQtyScaled);
    if (totalAvailable < requiredQtyScaled) {
      throw InsufficientStockException(
        'Insufficient eligible stock (required: $requiredQtyScaled, available: $totalAvailable).',
      );
    }

    var remainingNeed = requiredQtyScaled;
    final allocations = <({String batchId, int qtyScaled, int unitCostPaise})>[];

    for (final batch in eligible) {
      if (remainingNeed <= 0) break;
      final take = min(batch.remainingQtyScaled, remainingNeed);

      // Atomic conditional balance update preventing concurrent negative stock.
      final updatedRows = await _db.customUpdate(
        '''
        UPDATE inventory_batches
        SET remaining_qty_scaled = remaining_qty_scaled - ?
        WHERE id = ? AND remaining_qty_scaled >= ?
        ''',
        variables: [
          Variable.withInt(take),
          Variable.withString(batch.id),
          Variable.withInt(take),
        ],
        updates: {_db.inventoryBatches},
      );

      if (updatedRows != 1) {
        throw InsufficientStockException(
          'Concurrent stock conflict on batch ${batch.batchNumber}.',
        );
      }

      final newBalance = batch.remainingQtyScaled - take;
      final totalCost = (take * batch.unitCostPaise) ~/ 10000;
      final ledgerId = _uuid.v4();

      await _db.into(_db.stockLedger).insert(
            StockLedgerCompanion.insert(
              id: ledgerId,
              inventoryItemId: inventoryItemId,
              locationId: locationId,
              batchId: batch.id,
              movementType: movementType,
              quantityDeltaScaled: -take,
              batchBalanceAfterScaled: newBalance,
              unitCostPaise: batch.unitCostPaise,
              totalCostPaise: totalCost,
              sourceType: sourceType,
              sourceId: sourceId,
              createdBy: actorUserId,
              createdAt: now,
            ),
          );

      await _db.into(_db.stockFifoAllocations).insert(
            StockFifoAllocationsCompanion.insert(
              id: _uuid.v4(),
              stockLedgerId: ledgerId,
              batchId: batch.id,
              allocatedQtyScaled: take,
              unitCostPaise: batch.unitCostPaise,
              totalCostPaise: totalCost,
            ),
          );

      allocations.add(
        (batchId: batch.id, qtyScaled: take, unitCostPaise: batch.unitCostPaise),
      );
      remainingNeed -= take;
    }

    return allocations;
  }

  /// Creates a new batch and corresponding RECEIPT / TRANSFER_IN / RETURN_IN ledger row.
  Future<String> creditNewBatchInTx({
    required String inventoryItemId,
    required String locationId,
    String? grnItemId,
    String? parentBatchId,
    required String batchNumber,
    String? expiryDate,
    String batchStatus = 'AVAILABLE',
    required int qtyScaled,
    required int unitCostPaise,
    required String movementType,
    required String sourceType,
    required String sourceId,
    required String actorUserId,
  }) async {
    if (qtyScaled <= 0) {
      throw ArgumentError('Batch credit quantity must be positive.');
    }

    final batchId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.into(_db.inventoryBatches).insert(
          InventoryBatchesCompanion.insert(
            id: batchId,
            inventoryItemId: inventoryItemId,
            locationId: locationId,
            grnItemId: Value(grnItemId),
            parentBatchId: Value(parentBatchId),
            batchNumber: batchNumber,
            expiryDate: Value(expiryDate),
            batchStatus: Value(batchStatus),
            receivedQtyScaled: qtyScaled,
            remainingQtyScaled: qtyScaled,
            unitCostPaise: unitCostPaise,
            receivedAt: now,
          ),
        );

    await _db.into(_db.stockLedger).insert(
          StockLedgerCompanion.insert(
            id: _uuid.v4(),
            inventoryItemId: inventoryItemId,
            locationId: locationId,
            batchId: batchId,
            movementType: movementType,
            quantityDeltaScaled: qtyScaled,
            batchBalanceAfterScaled: qtyScaled,
            unitCostPaise: unitCostPaise,
            totalCostPaise: (qtyScaled * unitCostPaise) ~/ 10000,
            sourceType: sourceType,
            sourceId: sourceId,
            createdBy: actorUserId,
            createdAt: now,
          ),
        );

    return batchId;
  }

  Future<String> createInventoryItem({
    required String name,
    required String categoryId,
    required String baseUnitId,
    required String defaultLocationId,
    int minStockScaled = 0,
    int maxStockScaled = 0,
    int reorderLevelScaled = 0,
    String? barcode,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Item name is required.');
    final id = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final code = await _sequences.nextCode('ITEM', defaultPadLength: 5);
      await _db.into(_db.inventoryItems).insert(
            InventoryItemsCompanion.insert(
              id: id,
              itemCode: code,
              name: name.trim(),
              categoryId: categoryId,
              baseUnitId: baseUnitId,
              minStockScaled: Value(minStockScaled),
              maxStockScaled: Value(maxStockScaled),
              reorderLevelScaled: Value(reorderLevelScaled),
              defaultLocationId: defaultLocationId,
              barcode: Value(barcode?.trim()),
              createdAt: now,
              updatedAt: now,
            ),
          );
    });
    return id;
  }

  Future<String> createSupplier({
    required String createdByUserId,
    required String name,
    required String mobileNumber,
    String? email,
    String? address,
    String? gstNumber,
    int paymentTermsDays = 0,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Supplier name is required.');
    final id = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final code = await _sequences.nextCode('SUP', defaultPadLength: 4);
      await _db.into(_db.suppliers).insert(
            SuppliersCompanion.insert(
              id: id,
              supplierCode: code,
              name: name.trim(),
              mobileNumber: mobileNumber.trim(),
              email: Value(email?.trim()),
              address: Value(address?.trim()),
              gstNumber: Value(gstNumber?.trim()),
              paymentTermsDays: Value(paymentTermsDays),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'SUPPLIER_CREATED',
        entityType: 'SUPPLIER',
        entityId: id,
        actorUserId: createdByUserId,
        summary: 'Created supplier $code (${name.trim()}).',
        createdAt: now,
      );
    });
    return id;
  }

  Future<void> mapSupplierItemAndPrice({
    required String supplierId,
    required String inventoryItemId,
    required int unitPricePaise,
    required String effectiveFromDate,
    required String actorUserId,
    bool isPreferred = false,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      var mapping = await (_db.select(_db.supplierItems)
            ..where((si) =>
                si.supplierId.equals(supplierId) &
                si.inventoryItemId.equals(inventoryItemId)))
          .getSingleOrNull();

      final String siId;
      if (mapping == null) {
        siId = _uuid.v4();
        await _db.into(_db.supplierItems).insert(
              SupplierItemsCompanion.insert(
                id: siId,
                supplierId: supplierId,
                inventoryItemId: inventoryItemId,
                isPreferred: Value(isPreferred),
              ),
            );
      } else {
        siId = mapping.id;
      }

      await _db.into(_db.supplierPriceHistory).insert(
            SupplierPriceHistoryCompanion.insert(
              id: _uuid.v4(),
              supplierItemId: siId,
              unitPricePaise: unitPricePaise,
              effectiveFromDate: effectiveFromDate,
              createdBy: actorUserId,
              createdAt: now,
            ),
          );
    });
  }

  Future<String> createPurchaseOrder({
    required String supplierId,
    required String orderDate,
    String? expectedDate,
    required List<PoItemInput> items,
    required String createdByUserId,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Purchase order must have at least one item.');
    }

    final poId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final poNo = await _sequences.nextCode('PO', defaultPadLength: 6);
      var totalPaise = 0;
      for (final item in items) {
        totalPaise += (item.orderedQtyScaled * item.unitPricePaise) ~/ 10000;
      }

      await _db.into(_db.purchaseOrders).insert(
            PurchaseOrdersCompanion.insert(
              id: poId,
              poNumber: poNo,
              supplierId: supplierId,
              orderDate: orderDate,
              expectedDate: Value(expectedDate),
              totalAmountPaise: Value(totalPaise),
              createdBy: createdByUserId,
              createdAt: now,
              updatedAt: now,
            ),
          );

      for (final item in items) {
        final lineTotal =
            (item.orderedQtyScaled * item.unitPricePaise) ~/ 10000;
        await _db.into(_db.purchaseOrderItems).insert(
              PurchaseOrderItemsCompanion.insert(
                id: _uuid.v4(),
                purchaseOrderId: poId,
                inventoryItemId: item.inventoryItemId,
                unitId: item.unitId,
                orderedQtyScaled: item.orderedQtyScaled,
                unitPricePaise: item.unitPricePaise,
                lineTotalPaise: lineTotal,
              ),
            );
      }

      await _audit.logEvent(
        eventType: 'PO_CREATED',
        entityType: 'PURCHASE_ORDER',
        entityId: poId,
        actorUserId: createdByUserId,
        summary: 'Created purchase order $poNo.',
        createdAt: now,
      );
    });

    return poId;
  }

  Future<String> submitPurchaseOrderForApproval({
    required String poId,
    required String requestedByUserId,
    String reason = 'Purchase order approval',
  }) async {
    final now = DateTime.now().toUtc();
    final approvalId = _uuid.v4();

    await _db.transaction(() async {
      final po = await (_db.select(_db.purchaseOrders)
            ..where((p) => p.id.equals(poId)))
          .getSingleOrNull();
      if (po == null || po.status != 'DRAFT') {
        throw StateError('Draft purchase order not found.');
      }

      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'PURCHASE_ORDER',
              sourceType: 'PURCHASE_ORDER',
              sourceId: poId,
              requestedBy: requestedByUserId,
              requestedAt: now,
              requestReason: reason,
            ),
          );

      await (_db.update(_db.purchaseOrders)..where((p) => p.id.equals(poId)))
          .write(
        PurchaseOrdersCompanion(
          status: const Value('PENDING_APPROVAL'),
          approvalRequestId: Value(approvalId),
          updatedAt: Value(now),
        ),
      );
    });

    return approvalId;
  }

  Future<void> decidePurchaseOrder({
    required String poId,
    required String decidedByUserId,
    required bool approve,
    required String reason,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final po = await (_db.select(_db.purchaseOrders)
            ..where((p) => p.id.equals(poId)))
          .getSingleOrNull();
      if (po == null || po.status != 'PENDING_APPROVAL') {
        throw StateError('Pending purchase order not found.');
      }

      final approvalId = po.approvalRequestId;
      if (approvalId != null) {
        final req = await (_db.select(_db.approvalRequests)
              ..where((a) => a.id.equals(approvalId)))
            .getSingle();
        if (req.requestedBy == decidedByUserId) {
          throw StateError(
            'Maker-checker violation: requester cannot approve own PO.',
          );
        }

        await (_db.update(_db.approvalRequests)
              ..where((a) => a.id.equals(approvalId)))
            .write(
          ApprovalRequestsCompanion(
            status: Value(approve ? 'APPROVED' : 'REJECTED'),
            decidedBy: Value(decidedByUserId),
            decidedAt: Value(now),
            decisionReason: Value(reason.trim()),
          ),
        );

        await _db.into(_db.approvalActions).insert(
              ApprovalActionsCompanion.insert(
                id: _uuid.v4(),
                approvalRequestId: approvalId,
                action: approve ? 'APPROVE' : 'REJECT',
                actorUserId: decidedByUserId,
                reason: Value(reason.trim()),
                actedAt: now,
              ),
            );
      }

      await (_db.update(_db.purchaseOrders)..where((p) => p.id.equals(poId)))
          .write(
        PurchaseOrdersCompanion(
          status: Value(approve ? 'APPROVED' : 'REJECTED'),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> revisePurchaseOrder({
    required String poId,
    required String revisedByUserId,
    required String reason,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final po = await (_db.select(_db.purchaseOrders)
            ..where((p) => p.id.equals(poId)))
          .getSingle();
      final items = await (_db.select(_db.purchaseOrderItems)
            ..where((i) => i.purchaseOrderId.equals(poId)))
          .get();

      await _db.into(_db.purchaseOrderRevisions).insert(
            PurchaseOrderRevisionsCompanion.insert(
              id: _uuid.v4(),
              purchaseOrderId: poId,
              revisionNo: po.revisionNo,
              snapshotJson: jsonEncode({
                'poNumber': po.poNumber,
                'totalAmountPaise': po.totalAmountPaise,
                'itemCount': items.length,
              }),
              reason: reason.trim(),
              revisedBy: revisedByUserId,
              revisedAt: now,
            ),
          );

      await (_db.update(_db.purchaseOrders)..where((p) => p.id.equals(poId)))
          .write(
        PurchaseOrdersCompanion(
          revisionNo: Value(po.revisionNo + 1),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<String> receiveGoodsWithInspection({
    required String poId,
    required String locationId,
    required String receivedDate,
    required List<GrnLineInput> lines,
    required String actorUserId,
    String? remarks,
  }) async {
    if (lines.isEmpty) throw ArgumentError('GRN must have at least one line.');

    final grnId = _uuid.v4();
    final inspectionId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final po = await (_db.select(_db.purchaseOrders)
            ..where((p) => p.id.equals(poId)))
          .getSingleOrNull();
      if (po == null ||
          (po.status != 'APPROVED' && po.status != 'PARTIALLY_RECEIVED')) {
        throw StateError('Purchase order must be APPROVED to receive goods.');
      }

      final grnNo = await _sequences.nextCode('GRN', defaultPadLength: 6);
      final qiNo = await _sequences.nextCode('QI', defaultPadLength: 6);

      await _db.into(_db.goodsReceipts).insert(
            GoodsReceiptsCompanion.insert(
              id: grnId,
              grnNumber: grnNo,
              purchaseOrderId: poId,
              locationId: locationId,
              receivedDate: receivedDate,
              status: const Value('POSTED'),
              receivedBy: actorUserId,
              createdAt: now,
            ),
          );

      var anyRejectedOrDamaged = false;
      var anyAccepted = false;
      for (final line in lines) {
        if (line.acceptedQtyScaled +
                line.damagedQtyScaled +
                line.rejectedQtyScaled !=
            line.deliveredQtyScaled) {
          throw ArgumentError(
            'Accepted + Damaged + Rejected must equal Delivered quantity.',
          );
        }
        if (line.acceptedQtyScaled > 0) anyAccepted = true;
        if (line.damagedQtyScaled > 0 || line.rejectedQtyScaled > 0) {
          anyRejectedOrDamaged = true;
        }
      }

      final inspStatus = !anyAccepted
          ? 'FAILED'
          : anyRejectedOrDamaged
              ? 'PARTIAL'
              : 'PASSED';

      await _db.into(_db.qualityInspections).insert(
            QualityInspectionsCompanion.insert(
              id: inspectionId,
              inspectionNo: qiNo,
              sourceType: 'GOODS_RECEIPT',
              sourceId: grnId,
              status: inspStatus,
              remarks: Value(remarks),
              inspectedBy: actorUserId,
              inspectedAt: now,
            ),
          );

      for (final line in lines) {
        final poItem = await (_db.select(_db.purchaseOrderItems)
              ..where((i) => i.id.equals(line.poItemId)))
            .getSingle();

        final grnItemId = _uuid.v4();
        await _db.into(_db.goodsReceiptItems).insert(
              GoodsReceiptItemsCompanion.insert(
                id: grnItemId,
                goodsReceiptId: grnId,
                poItemId: poItem.id,
                inventoryItemId: poItem.inventoryItemId,
                deliveredQtyScaled: line.deliveredQtyScaled,
                acceptedQtyScaled: Value(line.acceptedQtyScaled),
                damagedQtyScaled: Value(line.damagedQtyScaled),
                rejectedQtyScaled: Value(line.rejectedQtyScaled),
                batchNumber: line.batchNumber,
                expiryDate: Value(line.expiryDate),
                unitCostPaise: poItem.unitPricePaise,
              ),
            );

        await _db.into(_db.qualityInspectionItems).insert(
              QualityInspectionItemsCompanion.insert(
                id: _uuid.v4(),
                qualityInspectionId: inspectionId,
                sourceItemId: grnItemId,
                inventoryItemId: poItem.inventoryItemId,
                inspectedQtyScaled: line.deliveredQtyScaled,
                acceptedQtyScaled: line.acceptedQtyScaled,
                damagedQtyScaled: line.damagedQtyScaled,
                rejectedQtyScaled: line.rejectedQtyScaled,
              ),
            );

        if (line.acceptedQtyScaled > 0) {
          await creditNewBatchInTx(
            inventoryItemId: poItem.inventoryItemId,
            locationId: locationId,
            grnItemId: grnItemId,
            batchNumber: line.batchNumber,
            expiryDate: line.expiryDate,
            qtyScaled: line.acceptedQtyScaled,
            unitCostPaise: poItem.unitPricePaise,
            movementType: 'RECEIPT',
            sourceType: 'GRN_ACCEPT',
            sourceId: grnId,
            actorUserId: actorUserId,
          );

          await (_db.update(_db.purchaseOrderItems)
                ..where((i) => i.id.equals(poItem.id)))
              .write(
            PurchaseOrderItemsCompanion(
              receivedQtyScaled:
                  Value(poItem.receivedQtyScaled + line.acceptedQtyScaled),
            ),
          );
        }
      }

      // Update PO status (PARTIALLY_RECEIVED vs RECEIVED)
      final updatedItems = await (_db.select(_db.purchaseOrderItems)
            ..where((i) => i.purchaseOrderId.equals(poId)))
          .get();
      final allReceived = updatedItems.every(
        (i) => i.receivedQtyScaled >= i.orderedQtyScaled,
      );

      await (_db.update(_db.purchaseOrders)..where((p) => p.id.equals(poId)))
          .write(
        PurchaseOrdersCompanion(
          status: Value(allReceived ? 'RECEIVED' : 'PARTIALLY_RECEIVED'),
          updatedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: 'GOODS_RECEIVED',
        entityType: 'GOODS_RECEIPT',
        entityId: grnId,
        actorUserId: actorUserId,
        summary: 'Posted GRN $grnNo (Inspection: $inspStatus).',
        createdAt: now,
      );
    });

    return grnId;
  }

  Future<String> createSupplierInvoice({
    required String supplierId,
    String? goodsReceiptId,
    required String invoiceNo,
    required String invoiceDate,
    required String dueDate,
    required List<({String? poItemId, String? grnItemId, String inventoryItemId, int qtyScaled, int unitPricePaise, int taxAmountPaise})> lines,
    required String createdByUserId,
  }) async {
    final invoiceId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      var totalPaise = 0;
      for (final l in lines) {
        totalPaise +=
            ((l.qtyScaled * l.unitPricePaise) ~/ 10000) + l.taxAmountPaise;
      }

      await _db.into(_db.supplierInvoices).insert(
            SupplierInvoicesCompanion.insert(
              id: invoiceId,
              invoiceNo: invoiceNo.trim(),
              supplierId: supplierId,
              goodsReceiptId: Value(goodsReceiptId),
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              totalAmountPaise: totalPaise,
              createdBy: createdByUserId,
              createdAt: now,
            ),
          );

      for (final l in lines) {
        final lineTotal =
            ((l.qtyScaled * l.unitPricePaise) ~/ 10000) + l.taxAmountPaise;
        await _db.into(_db.supplierInvoiceLines).insert(
              SupplierInvoiceLinesCompanion.insert(
                id: _uuid.v4(),
                supplierInvoiceId: invoiceId,
                poItemId: Value(l.poItemId),
                grnItemId: Value(l.grnItemId),
                inventoryItemId: l.inventoryItemId,
                qtyScaled: l.qtyScaled,
                unitPricePaise: l.unitPricePaise,
                taxAmountPaise: Value(l.taxAmountPaise),
                lineTotalPaise: lineTotal,
              ),
            );
      }

      if (totalPaise > 0) {
        final coaAccounts = await _db.select(_db.chartOfAccounts).get();
        if (coaAccounts.isNotEmpty) {
          await _accounting.postMappedEventInTx(
            eventCode: 'SUPPLIER_PURCHASE',
            entryDate: invoiceDate,
            amountPaise: totalPaise,
            narration: 'Supplier invoice $invoiceNo',
            postedByUserId: createdByUserId,
            sourceType: 'SUPPLIER_INVOICE',
            sourceId: invoiceId,
            supplierId: supplierId,
          );
        }
      }
    });

    return invoiceId;
  }

  Future<String> recordSupplierPayment({
    required String supplierId,
    required String paymentMethodCode,
    required String paymentDate,
    required int amountPaise,
    required Map<String, int> invoiceAllocationsPaise,
    String? referenceNo,
    required String paidByUserId,
  }) async {
    if (amountPaise <= 0) {
      throw ArgumentError('Payment amount must be positive.');
    }
    final allocatedSum =
        invoiceAllocationsPaise.values.fold<int>(0, (s, v) => s + v);
    if (allocatedSum > amountPaise) {
      throw ArgumentError('Allocations cannot exceed payment amount.');
    }

    final paymentId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final payNo = await _sequences.nextCode('SPAY', defaultPadLength: 6);
      await _db.into(_db.supplierPayments).insert(
            SupplierPaymentsCompanion.insert(
              id: paymentId,
              paymentNo: payNo,
              supplierId: supplierId,
              paymentMethodCode: paymentMethodCode,
              paymentDate: paymentDate,
              amountPaise: amountPaise,
              referenceNo: Value(referenceNo),
              paidBy: paidByUserId,
              paidAt: now,
            ),
          );

      for (final entry in invoiceAllocationsPaise.entries) {
        final inv = await (_db.select(_db.supplierInvoices)
              ..where((i) => i.id.equals(entry.key)))
            .getSingle();
        final outstanding = inv.totalAmountPaise - inv.paidAmountPaise;
        if (entry.value > outstanding) {
          throw ArgumentError(
            'Allocation exceeds invoice ${inv.invoiceNo} outstanding.',
          );
        }

        await _db.into(_db.supplierPaymentAllocations).insert(
              SupplierPaymentAllocationsCompanion.insert(
                id: _uuid.v4(),
                supplierPaymentId: paymentId,
                supplierInvoiceId: inv.id,
                allocatedPaise: entry.value,
              ),
            );

        final newPaid = inv.paidAmountPaise + entry.value;
        await (_db.update(_db.supplierInvoices)
              ..where((i) => i.id.equals(inv.id)))
            .write(
          SupplierInvoicesCompanion(
            paidAmountPaise: Value(newPaid),
            status: Value(
              newPaid >= inv.totalAmountPaise ? 'PAID' : 'PARTIALLY_PAID',
            ),
          ),
        );
      }

      final coaAccounts = await _db.select(_db.chartOfAccounts).get();
      if (coaAccounts.isNotEmpty) {
        final cbAcct = await _accounting
            .getCashBankAccountForMethodInTx(paymentMethodCode);
        final jId = await _accounting.postMappedEventInTx(
          eventCode: 'SUPPLIER_PAYMENT',
          entryDate: paymentDate,
          amountPaise: amountPaise,
          narration: 'Supplier payment $payNo',
          postedByUserId: paidByUserId,
          sourceType: 'SUPPLIER_PAYMENT',
          sourceId: paymentId,
          creditAccountIdOverride: cbAcct.coaAccountId,
          supplierId: supplierId,
        );
        await _accounting.postCashBankTransactionInTx(
          cashBankAccountId: cbAcct.id,
          transactionType: 'WITHDRAWAL',
          amountPaise: amountPaise,
          sourceType: 'SUPPLIER_PAYMENT',
          sourceId: paymentId,
          referenceNo: referenceNo ?? payNo,
          description: 'Supplier payment $payNo',
          journalEntryId: jId,
          transactionDate: paymentDate,
          actorUserId: paidByUserId,
        );
      }
    });

    return paymentId;
  }

  Future<void> approveAndIssueRequisition({
    required String requisitionId,
    required String approverUserId,
    required String reason,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final req = await (_db.select(_db.stockRequisitions)
            ..where((r) => r.id.equals(requisitionId)))
          .getSingleOrNull();
      if (req == null || req.status != 'PENDING_APPROVAL') {
        throw StateError('Pending requisition not found.');
      }

      if (req.approvalRequestId != null) {
        await (_db.update(_db.approvalRequests)
              ..where((a) => a.id.equals(req.approvalRequestId!)))
            .write(
          ApprovalRequestsCompanion(
            status: const Value('APPROVED'),
            decidedBy: Value(approverUserId),
            decidedAt: Value(now),
            decisionReason: Value(reason),
          ),
        );
      }

      final reqItems = await (_db.select(_db.stockRequisitionItems)
            ..where((i) => i.requisitionId.equals(requisitionId)))
          .get();

      final issueId = _uuid.v4();
      final issueNo = await _sequences.nextCode('ISS', defaultPadLength: 6);
      await _db.into(_db.stockIssues).insert(
            StockIssuesCompanion.insert(
              id: issueId,
              issueNo: issueNo,
              requisitionId: requisitionId,
              fromLocationId: req.fromLocationId,
              issuedBy: approverUserId,
              issuedAt: now,
            ),
          );

      for (final item in reqItems) {
        final allocations = await deductFifoStockInTx(
          inventoryItemId: item.inventoryItemId,
          locationId: req.fromLocationId,
          requiredQtyScaled: item.requestedQtyScaled,
          movementType: 'ISSUE',
          sourceType: 'STOCK_ISSUE',
          sourceId: issueId,
          actorUserId: approverUserId,
        );

        for (final alloc in allocations) {
          final srcBatch = await (_db.select(_db.inventoryBatches)
                ..where((b) => b.id.equals(alloc.batchId)))
              .getSingle();
          await creditNewBatchInTx(
            inventoryItemId: item.inventoryItemId,
            locationId: req.toLocationId,
            parentBatchId: alloc.batchId,
            batchNumber: srcBatch.batchNumber,
            expiryDate: srcBatch.expiryDate,
            qtyScaled: alloc.qtyScaled,
            unitCostPaise: alloc.unitCostPaise,
            movementType: 'TRANSFER_IN',
            sourceType: 'STOCK_ISSUE',
            sourceId: issueId,
            actorUserId: approverUserId,
          );
        }

        await _db.into(_db.stockIssueItems).insert(
              StockIssueItemsCompanion.insert(
                id: _uuid.v4(),
                stockIssueId: issueId,
                requisitionItemId: item.id,
                inventoryItemId: item.inventoryItemId,
                issuedQtyScaled: item.requestedQtyScaled,
              ),
            );

        await (_db.update(_db.stockRequisitionItems)
              ..where((i) => i.id.equals(item.id)))
            .write(
          StockRequisitionItemsCompanion(
            issuedQtyScaled: Value(item.requestedQtyScaled),
          ),
        );
      }

      await (_db.update(_db.stockRequisitions)
            ..where((r) => r.id.equals(requisitionId)))
          .write(const StockRequisitionsCompanion(status: Value('ISSUED')));
    });
  }

  Future<String> dispatchTransfer({
    required String fromLocationId,
    required String toLocationId,
    required Map<String, int> itemQtyScaled,
    required String dispatchedByUserId,
  }) async {
    if (fromLocationId == toLocationId) {
      throw ArgumentError('Source and destination locations must differ.');
    }

    final transferId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final trfNo = await _sequences.nextCode('TRF', defaultPadLength: 6);
      await _db.into(_db.stockTransfers).insert(
            StockTransfersCompanion.insert(
              id: transferId,
              transferNo: trfNo,
              fromLocationId: fromLocationId,
              toLocationId: toLocationId,
              dispatchedBy: dispatchedByUserId,
              dispatchedAt: now,
            ),
          );

      for (final entry in itemQtyScaled.entries) {
        final trfItemId = _uuid.v4();
        await _db.into(_db.stockTransferItems).insert(
              StockTransferItemsCompanion.insert(
                id: trfItemId,
                stockTransferId: transferId,
                inventoryItemId: entry.key,
                dispatchedQtyScaled: entry.value,
              ),
            );

        final allocs = await deductFifoStockInTx(
          inventoryItemId: entry.key,
          locationId: fromLocationId,
          requiredQtyScaled: entry.value,
          movementType: 'TRANSFER_OUT',
          sourceType: 'STOCK_TRANSFER_OUT',
          sourceId: transferId,
          actorUserId: dispatchedByUserId,
        );

        for (final alloc in allocs) {
          await _db.into(_db.stockTransferBatchAllocations).insert(
                StockTransferBatchAllocationsCompanion.insert(
                  id: _uuid.v4(),
                  transferItemId: trfItemId,
                  sourceBatchId: alloc.batchId,
                  allocatedQtyScaled: alloc.qtyScaled,
                  unitCostPaise: alloc.unitCostPaise,
                ),
              );
        }
      }
    });

    return transferId;
  }

  Future<String> receiveTransferWithInspection({
    required String stockTransferId,
    required List<TransferReceiptLineInput> lines,
    required String receivedByUserId,
  }) async {
    final receiptId = _uuid.v4();
    final inspectionId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final trf = await (_db.select(_db.stockTransfers)
            ..where((t) => t.id.equals(stockTransferId)))
          .getSingle();
      final recNo = await _sequences.nextCode('TREC', defaultPadLength: 6);
      final qiNo = await _sequences.nextCode('QI', defaultPadLength: 6);

      await _db.into(_db.stockTransferReceipts).insert(
            StockTransferReceiptsCompanion.insert(
              id: receiptId,
              receiptNo: recNo,
              stockTransferId: stockTransferId,
              receivedBy: receivedByUserId,
              receivedAt: now,
            ),
          );

      await _db.into(_db.qualityInspections).insert(
            QualityInspectionsCompanion.insert(
              id: inspectionId,
              inspectionNo: qiNo,
              sourceType: 'TRANSFER_RECEIPT',
              sourceId: receiptId,
              status: 'PASSED',
              inspectedBy: receivedByUserId,
              inspectedAt: now,
            ),
          );

      for (final line in lines) {
        final trfItem = await (_db.select(_db.stockTransferItems)
              ..where((i) => i.id.equals(line.transferItemId)))
            .getSingle();
        final totalLine =
            line.acceptedQtyScaled + line.damagedQtyScaled + line.rejectedQtyScaled;
        if (trfItem.receivedQtyScaled + totalLine >
            trfItem.dispatchedQtyScaled) {
          throw ArgumentError('Received quantity exceeds dispatched quantity.');
        }

        final srcBatch = await (_db.select(_db.inventoryBatches)
              ..where((b) => b.id.equals(line.sourceBatchId)))
            .getSingle();

        await _db.into(_db.stockTransferReceiptItems).insert(
              StockTransferReceiptItemsCompanion.insert(
                id: _uuid.v4(),
                transferReceiptId: receiptId,
                transferItemId: line.transferItemId,
                sourceBatchId: line.sourceBatchId,
                acceptedQtyScaled: line.acceptedQtyScaled,
                damagedQtyScaled: Value(line.damagedQtyScaled),
                rejectedQtyScaled: Value(line.rejectedQtyScaled),
              ),
            );

        if (line.acceptedQtyScaled > 0) {
          await creditNewBatchInTx(
            inventoryItemId: trfItem.inventoryItemId,
            locationId: trf.toLocationId,
            parentBatchId: srcBatch.id,
            batchNumber: srcBatch.batchNumber,
            expiryDate: srcBatch.expiryDate,
            qtyScaled: line.acceptedQtyScaled,
            unitCostPaise: srcBatch.unitCostPaise,
            movementType: 'TRANSFER_IN',
            sourceType: 'STOCK_TRANSFER_IN',
            sourceId: receiptId,
            actorUserId: receivedByUserId,
          );
        }

        await (_db.update(_db.stockTransferItems)
              ..where((i) => i.id.equals(trfItem.id)))
            .write(
          StockTransferItemsCompanion(
            receivedQtyScaled: Value(trfItem.receivedQtyScaled + totalLine),
          ),
        );
      }

      final allItems = await (_db.select(_db.stockTransferItems)
            ..where((i) => i.stockTransferId.equals(stockTransferId)))
          .get();
      final allDone = allItems.every(
        (i) => i.receivedQtyScaled >= i.dispatchedQtyScaled,
      );

      await (_db.update(_db.stockTransfers)
            ..where((t) => t.id.equals(stockTransferId)))
          .write(
        StockTransfersCompanion(
          status: Value(allDone ? 'RECEIVED' : 'PARTIALLY_RECEIVED'),
        ),
      );
    });

    return receiptId;
  }

  Future<void> recordInternalStockReturn({
    required String fromLocationId,
    required String toLocationId,
    required String inventoryItemId,
    required String batchId,
    required int returnedQtyScaled,
    required String conditionStatus, // REUSABLE | DAMAGED | REJECTED
    required String reason,
    required String actorUserId,
  }) async {
    final returnId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final retNo = await _sequences.nextCode('RET', defaultPadLength: 6);
      await _db.into(_db.stockReturns).insert(
            StockReturnsCompanion.insert(
              id: returnId,
              returnNo: retNo,
              fromLocationId: fromLocationId,
              toLocationId: toLocationId,
              reason: reason.trim(),
              returnedBy: actorUserId,
              returnedAt: now,
            ),
          );

      await _db.into(_db.stockReturnItems).insert(
            StockReturnItemsCompanion.insert(
              id: _uuid.v4(),
              stockReturnId: returnId,
              inventoryItemId: inventoryItemId,
              batchId: batchId,
              returnedQtyScaled: returnedQtyScaled,
              conditionStatus: conditionStatus,
            ),
          );

      final srcBatch = await (_db.select(_db.inventoryBatches)
            ..where((b) => b.id.equals(batchId)))
          .getSingle();

      // Deduct from source location if available, and credit destination with appropriate status.
      await deductFifoStockInTx(
        inventoryItemId: inventoryItemId,
        locationId: fromLocationId,
        requiredQtyScaled: returnedQtyScaled,
        movementType: 'TRANSFER_OUT',
        sourceType: 'STOCK_RETURN',
        sourceId: returnId,
        actorUserId: actorUserId,
      );

      await creditNewBatchInTx(
        inventoryItemId: inventoryItemId,
        locationId: toLocationId,
        parentBatchId: batchId,
        batchNumber: srcBatch.batchNumber,
        expiryDate: srcBatch.expiryDate,
        batchStatus: conditionStatus == 'REUSABLE' ? 'AVAILABLE' : 'DAMAGED',
        qtyScaled: returnedQtyScaled,
        unitCostPaise: srcBatch.unitCostPaise,
        movementType: 'RETURN_IN',
        sourceType: 'STOCK_RETURN',
        sourceId: returnId,
        actorUserId: actorUserId,
      );
    });
  }

  Future<void> createApprovedStockAdjustment({
    required String locationId,
    required String inventoryItemId,
    required String batchId,
    required String direction, // IN | OUT
    required int qtyScaled,
    required String reason,
    required String requestedByUserId,
    required String approvedBySuperAdminId,
  }) async {
    if (requestedByUserId == approvedBySuperAdminId) {
      throw StateError('Maker-checker violation on stock adjustment.');
    }
    final adjId = _uuid.v4();
    final approvalId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final adjNo = await _sequences.nextCode('ADJ', defaultPadLength: 6);
      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'STOCK_ADJUSTMENT',
              sourceType: 'STOCK_ADJUSTMENT',
              sourceId: adjId,
              requestedBy: requestedByUserId,
              requestedAt: now,
              requestReason: reason.trim(),
              status: const Value('APPROVED'),
              decidedBy: Value(approvedBySuperAdminId),
              decidedAt: Value(now),
              decisionReason: Value(reason.trim()),
            ),
          );

      await _db.into(_db.stockAdjustments).insert(
            StockAdjustmentsCompanion.insert(
              id: adjId,
              adjustmentNo: adjNo,
              locationId: locationId,
              reason: reason.trim(),
              approvalRequestId: approvalId,
              createdBy: requestedByUserId,
              createdAt: now,
            ),
          );

      await _db.into(_db.stockAdjustmentItems).insert(
            StockAdjustmentItemsCompanion.insert(
              id: _uuid.v4(),
              stockAdjustmentId: adjId,
              inventoryItemId: inventoryItemId,
              batchId: batchId,
              direction: direction,
              qtyScaled: qtyScaled,
            ),
          );

      final batch = await (_db.select(_db.inventoryBatches)
            ..where((b) => b.id.equals(batchId)))
          .getSingle();

      final delta = direction == 'IN' ? qtyScaled : -qtyScaled;
      final newBal = batch.remainingQtyScaled + delta;
      if (newBal < 0) {
        throw InsufficientStockException('Adjustment would cause negative stock.');
      }

      await (_db.update(_db.inventoryBatches)
            ..where((b) => b.id.equals(batchId)))
          .write(InventoryBatchesCompanion(remainingQtyScaled: Value(newBal)));

      await _db.into(_db.stockLedger).insert(
            StockLedgerCompanion.insert(
              id: _uuid.v4(),
              inventoryItemId: inventoryItemId,
              locationId: locationId,
              batchId: batchId,
              movementType:
                  direction == 'IN' ? 'ADJUSTMENT_IN' : 'ADJUSTMENT_OUT',
              quantityDeltaScaled: delta,
              batchBalanceAfterScaled: newBal,
              unitCostPaise: batch.unitCostPaise,
              totalCostPaise: (qtyScaled * batch.unitCostPaise) ~/ 10000,
              sourceType: 'STOCK_ADJUSTMENT',
              sourceId: adjId,
              createdBy: approvedBySuperAdminId,
              createdAt: now,
            ),
          );
    });
  }

  /// Verifies that every batch's cached remainingQtyScaled equals SUM(stock_ledger.quantityDeltaScaled).
  Future<bool> reconcileBatchLedgerBalances() async {
    final batches = await _db.select(_db.inventoryBatches).get();
    final ledger = await _db.select(_db.stockLedger).get();

    for (final b in batches) {
      final sumDelta = ledger
          .where((l) => l.batchId == b.id)
          .fold<int>(0, (s, l) => s + l.quantityDeltaScaled);
      if (sumDelta != b.remainingQtyScaled) return false;
    }
    return true;
  }

  Future<List<InventoryItemView>> listInventoryItemsView() async {
    final items = await (_db.select(_db.inventoryItems)
          ..orderBy([(i) => OrderingTerm.asc(i.name)]))
        .get();
    final cats = await _db.select(_db.inventoryCategories).get();
    final catMap = {for (final c in cats) c.id: c.name};
    final units = await _db.select(_db.units).get();
    final unitMap = {for (final u in units) u.id: u.code};
    final locs = await _db.select(_db.storageLocations).get();
    final locMap = {for (final l in locs) l.id: l.name};
    final batches = await (_db.select(_db.inventoryBatches)
          ..where((b) => b.batchStatus.equals('AVAILABLE')))
        .get();

    return items.map((i) {
      final totalStock = batches
          .where((b) => b.inventoryItemId == i.id)
          .fold<int>(0, (s, b) => s + b.remainingQtyScaled);
      return InventoryItemView(
        id: i.id,
        itemCode: i.itemCode,
        name: i.name,
        categoryName: catMap[i.categoryId] ?? '',
        unitCode: unitMap[i.baseUnitId] ?? '',
        locationName: locMap[i.defaultLocationId] ?? '',
        totalStockScaled: totalStock,
        reorderLevelScaled: i.reorderLevelScaled,
        isLowStock: totalStock <= i.reorderLevelScaled && i.reorderLevelScaled > 0,
        isActive: i.isActive,
      );
    }).toList();
  }

  Future<List<InventoryBatchView>> listBatchesView() async {
    final batches = await (_db.select(_db.inventoryBatches)
          ..orderBy([(b) => OrderingTerm.desc(b.receivedAt)]))
        .get();
    final items = await _db.select(_db.inventoryItems).get();
    final itemMap = {for (final i in items) i.id: i.name};
    final locs = await _db.select(_db.storageLocations).get();
    final locMap = {for (final l in locs) l.id: l.name};

    return batches.map((b) {
      return InventoryBatchView(
        id: b.id,
        itemName: itemMap[b.inventoryItemId] ?? '',
        locationName: locMap[b.locationId] ?? '',
        batchNumber: b.batchNumber,
        expiryDate: b.expiryDate,
        batchStatus: b.batchStatus,
        remainingQtyScaled: b.remainingQtyScaled,
        unitCostPaise: b.unitCostPaise,
        parentBatchId: b.parentBatchId,
      );
    }).toList();
  }

  Future<List<StockLedgerView>> listStockLedgerView() async {
    final rows = await (_db.select(_db.stockLedger)
          ..orderBy([(l) => OrderingTerm.desc(l.createdAt)])
          ..limit(200))
        .get();
    final items = await _db.select(_db.inventoryItems).get();
    final itemMap = {for (final i in items) i.id: i.name};
    final locs = await _db.select(_db.storageLocations).get();
    final locMap = {for (final l in locs) l.id: l.name};

    return rows.map((r) {
      return StockLedgerView(
        id: r.id,
        itemName: itemMap[r.inventoryItemId] ?? '',
        locationName: locMap[r.locationId] ?? '',
        movementType: r.movementType,
        quantityDeltaScaled: r.quantityDeltaScaled,
        batchBalanceAfterScaled: r.batchBalanceAfterScaled,
        totalCostPaise: r.totalCostPaise,
        sourceType: r.sourceType,
        createdAt: r.createdAt,
      );
    }).toList();
  }

  Future<int> getTotalStockValuationPaise() async {
    final batches = await (_db.select(_db.inventoryBatches)
          ..where((b) =>
              b.batchStatus.equals('AVAILABLE') &
              b.remainingQtyScaled.isBiggerThanValue(0)))
        .get();
    return batches.fold<int>(
      0,
      (sum, b) => sum + ((b.remainingQtyScaled * b.unitCostPaise) ~/ 10000),
    );
  }
}
