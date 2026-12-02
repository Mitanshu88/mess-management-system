import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../finance/data/accounting_repository.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/bar_models.dart';

class BarRepository {
  BarRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
    InventoryRepository? inventoryRepository,
    PaymentRepository? paymentRepository,
    AccountingRepository? accountingRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _inventory = inventoryRepository ?? InventoryRepository(_db),
        _payments = paymentRepository ?? PaymentRepository(_db),
        _accounting = accountingRepository ?? AccountingRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;
  final InventoryRepository _inventory;
  final PaymentRepository _payments;
  final AccountingRepository _accounting;

  static const _uuid = Uuid();

  Future<void> _requireActiveSuperAdmin(String userId) async {
    final user = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null || user.accountStatus != 'ACTIVE') {
      throw StateError('An active Super Admin account is required.');
    }
    final superRole = await (_db.select(_db.userRoles)
          ..where((r) => r.roleCode.equals('SUPER_ADMIN')))
        .getSingle();
    if (user.roleId != superRole.id) {
      throw StateError('Only a Super Admin can authorise this action.');
    }
  }

  Future<List<BarCategory>> listCategories() async {
    return (_db.select(_db.barCategories)
          ..where((c) => c.isActive.equals(true))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
  }

  Future<String> createBarItem({
    required String name,
    required String categoryId,
    required String inventoryItemId,
    required String baseUnitId,
    required int initialSellingPricePaise,
    required String effectiveFromDate,
    bool isReusableOnReversal = false,
    bool requiresInspectionOnReversal = true,
    required String actorUserId,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Bar item name is required.');
    if (initialSellingPricePaise < 0) {
      throw ArgumentError('Selling price cannot be negative.');
    }

    final itemId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final code = await _sequences.nextCode('BITEM', defaultPadLength: 4);
      await _db.into(_db.barItems).insert(
            BarItemsCompanion.insert(
              id: itemId,
              itemCode: code,
              name: name.trim(),
              categoryId: categoryId,
              inventoryItemId: inventoryItemId,
              baseUnitId: baseUnitId,
              isReusableOnReversal: Value(isReusableOnReversal),
              requiresInspectionOnReversal: Value(requiresInspectionOnReversal),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _db.into(_db.barItemPrices).insert(
            BarItemPricesCompanion.insert(
              id: _uuid.v4(),
              barItemId: itemId,
              sellingPricePaise: initialSellingPricePaise,
              effectiveFromDate: effectiveFromDate,
              createdBy: actorUserId,
              createdAt: now,
            ),
          );
    });

    return itemId;
  }

  Future<void> addItemPrice({
    required String barItemId,
    required int sellingPricePaise,
    required String effectiveFromDate,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.into(_db.barItemPrices).insert(
          BarItemPricesCompanion.insert(
            id: _uuid.v4(),
            barItemId: barItemId,
            sellingPricePaise: sellingPricePaise,
            effectiveFromDate: effectiveFromDate,
            createdBy: actorUserId,
            createdAt: now,
          ),
        );
  }

  Future<void> setEligibilityRule({
    required String memberCategoryId,
    required bool isEligible,
    required int maxOutstandingPaise,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    final existing = await (_db.select(_db.barEligibilityRules)
          ..where((r) => r.memberCategoryId.equals(memberCategoryId)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.barEligibilityRules).insert(
            BarEligibilityRulesCompanion.insert(
              id: _uuid.v4(),
              memberCategoryId: memberCategoryId,
              isEligible: Value(isEligible),
              maxOutstandingPaise: maxOutstandingPaise,
              updatedBy: Value(actorUserId),
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.barEligibilityRules)
            ..where((r) => r.id.equals(existing.id)))
          .write(
        BarEligibilityRulesCompanion(
          isEligible: Value(isEligible),
          maxOutstandingPaise: Value(maxOutstandingPaise),
          updatedBy: Value(actorUserId),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<String> createBarSale({
    required String soldByUserId,
    required String saleType, // STANDARD | COMPLIMENTARY
    String? memberId,
    String? customerName,
    required List<BarSaleItemInput> items,
    int discountPaise = 0,
    String? discountReason,
    int memberAccountPaise = 0,
    List<BarPaymentSplitInput> directPayments = const [],
    String? complimentaryRecipient,
    String? complimentaryReason,
    String? superAdminApproverId,
    String? overrideReason,
    String? operationalDate,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Bar sale must contain at least one item.');
    }
    if (saleType != 'STANDARD' && saleType != 'COMPLIMENTARY') {
      throw ArgumentError('Invalid sale type.');
    }

    final today = operationalDate ?? DateUtilities.todayIstIsoDate();
    final now = DateTime.now().toUtc();
    final saleId = _uuid.v4();

    await _db.transaction(() async {
      final barStore = await (_db.select(_db.storageLocations)
            ..where((l) => l.code.equals('BAR_STORE')))
          .getSingle();

      // Member eligibility check if memberId provided
      String? eligibilityApprovalId;
      if (memberId != null) {
        final member = await (_db.select(_db.members)
              ..where((m) => m.id.equals(memberId)))
            .getSingleOrNull();
        if (member == null || member.status != 'ACTIVE') {
          throw StateError('Member is inactive or not found.');
        }

        final rule = await (_db.select(_db.barEligibilityRules)
              ..where((r) => r.memberCategoryId.equals(member.currentCategoryId)))
            .getSingleOrNull();

        var needsOverride = false;
        if (rule != null && !rule.isEligible) {
          needsOverride = true;
        }
        if (rule != null && memberAccountPaise > 0) {
          final existingSales = await (_db.select(_db.barSales)
                ..where((s) =>
                    s.memberId.equals(memberId) &
                    s.status.equals('REVERSED').not()))
              .get();
          final currentExposure = existingSales.fold<int>(
            0,
            (sum, s) => sum + s.memberAccountPaise,
          );
          if (currentExposure + memberAccountPaise > rule.maxOutstandingPaise) {
            needsOverride = true;
          }
        }

        if (needsOverride) {
          if (superAdminApproverId == null ||
              (overrideReason?.trim().isEmpty ?? true)) {
            throw StateError(
              'Member is ineligible or exceeds Bar outstanding limit. Super Admin override required.',
            );
          }
          await _requireActiveSuperAdmin(superAdminApproverId);
          eligibilityApprovalId = _uuid.v4();
          await _db.into(_db.approvalRequests).insert(
                ApprovalRequestsCompanion.insert(
                  id: eligibilityApprovalId,
                  actionType: 'BAR_ELIGIBILITY_OVERRIDE',
                  sourceType: 'BAR_SALE',
                  sourceId: saleId,
                  requestedBy: soldByUserId,
                  requestedAt: now,
                  requestReason: overrideReason!.trim(),
                  status: const Value('APPROVED'),
                  decidedBy: Value(superAdminApproverId),
                  decidedAt: Value(now),
                  decisionReason: Value(overrideReason.trim()),
                ),
              );
        }
      }

      // Calculate line items and check price overrides
      var subtotalPaise = 0;
      final resolvedItems = <({
        BarItem barItem,
        int qtyScaled,
        int catalogPricePaise,
        int appliedPricePaise,
        String? priceOverrideApprovalId,
        int lineTotalPaise,
      })>[];

      for (final input in items) {
        final barItem = await (_db.select(_db.barItems)
              ..where((b) => b.id.equals(input.barItemId)))
            .getSingleOrNull();
        if (barItem == null || !barItem.isActive) {
          throw StateError('Selected bar item is inactive or unavailable.');
        }

        final priceRow = await (_db.select(_db.barItemPrices)
              ..where((p) =>
                  p.barItemId.equals(barItem.id) &
                  p.effectiveFromDate.isSmallerOrEqualValue(today))
              ..orderBy([(p) => OrderingTerm.desc(p.effectiveFromDate)])
              ..limit(1))
            .getSingleOrNull();
        if (priceRow == null) {
          throw StateError('No effective selling price for ${barItem.name}.');
        }

        final catalogPrice = priceRow.sellingPricePaise;
        final appliedPrice = input.overridePricePaise ?? catalogPrice;
        String? priceApprovalId;
        if (appliedPrice != catalogPrice) {
          if (superAdminApproverId == null ||
              (overrideReason?.trim().isEmpty ?? true)) {
            throw StateError(
              'Manual price override requires Super Admin approval and reason.',
            );
          }
          await _requireActiveSuperAdmin(superAdminApproverId);
          priceApprovalId = _uuid.v4();
          await _db.into(_db.approvalRequests).insert(
                ApprovalRequestsCompanion.insert(
                  id: priceApprovalId,
                  actionType: 'BAR_PRICE_OVERRIDE',
                  sourceType: 'BAR_SALE',
                  sourceId: saleId,
                  requestedBy: soldByUserId,
                  requestedAt: now,
                  requestReason: overrideReason!.trim(),
                  status: const Value('APPROVED'),
                  decidedBy: Value(superAdminApproverId),
                  decidedAt: Value(now),
                  decisionReason: Value(overrideReason.trim()),
                ),
              );
        }

        final lineTotal = (input.quantityScaled * appliedPrice) ~/ 10000;
        subtotalPaise += lineTotal;
        resolvedItems.add((
          barItem: barItem,
          qtyScaled: input.quantityScaled,
          catalogPricePaise: catalogPrice,
          appliedPricePaise: appliedPrice,
          priceOverrideApprovalId: priceApprovalId,
          lineTotalPaise: lineTotal,
        ));
      }

      if (discountPaise < 0 || discountPaise > subtotalPaise) {
        throw ArgumentError('Invalid discount amount.');
      }

      final totalPaise =
          saleType == 'COMPLIMENTARY' ? 0 : (subtotalPaise - discountPaise);
      final directPaidSum =
          directPayments.fold<int>(0, (s, p) => s + p.amountPaise);

      if (saleType == 'STANDARD') {
        if (memberAccountPaise > 0 && memberId == null) {
          throw ArgumentError('Member Account payment requires a member.');
        }
        if (directPaidSum + memberAccountPaise != totalPaise) {
          throw ArgumentError(
            'Split payments ($directPaidSum) + Member Account ($memberAccountPaise) must equal total ($totalPaise).',
          );
        }
      } else {
        // COMPLIMENTARY
        if (superAdminApproverId == null ||
            (complimentaryReason?.trim().isEmpty ?? true)) {
          throw StateError(
            'Complimentary transaction requires Super Admin authorisation and reason.',
          );
        }
        await _requireActiveSuperAdmin(superAdminApproverId);

        final limit = await (_db.select(_db.barComplimentaryLimits)
              ..where((l) => l.effectiveFromDate.isSmallerOrEqualValue(today))
              ..orderBy([(l) => OrderingTerm.desc(l.effectiveFromDate)])
              ..limit(1))
            .getSingleOrNull();

        if (limit != null) {
          final existingComp = await _db.select(_db.barComplimentaryRecords).get();
          final todayTotal = existingComp
              .where(
                (c) =>
                    DateUtilities.todayIstIsoDate(c.authorizedAt) == today,
              )
              .fold<int>(0, (s, c) => s + c.estimatedValuePaise);
          if (todayTotal + subtotalPaise > limit.maxDailyComplimentaryPaise &&
              (overrideReason?.trim().isEmpty ?? true)) {
            throw StateError(
              'Daily complimentary limit exceeded. Super Admin override reason required.',
            );
          }
        }
      }

      final txNo = await _sequences.nextCode('BAR', defaultPadLength: 6);
      await _db.into(_db.barSales).insert(
            BarSalesCompanion.insert(
              id: saleId,
              transactionNo: txNo,
              saleType: saleType,
              memberId: Value(memberId),
              customerName: Value(customerName?.trim()),
              subtotalPaise: subtotalPaise,
              discountPaise: Value(discountPaise),
              totalPaise: totalPaise,
              directPaymentTargetPaise: Value(directPaidSum),
              memberAccountPaise: Value(memberAccountPaise),
              eligibilityApprovalId: Value(eligibilityApprovalId),
              saleDate: today,
              soldBy: soldByUserId,
              soldAt: now,
            ),
          );

      for (final item in resolvedItems) {
        final saleItemId = _uuid.v4();
        await _db.into(_db.barSaleItems).insert(
              BarSaleItemsCompanion.insert(
                id: saleItemId,
                barSaleId: saleId,
                barItemId: item.barItem.id,
                quantityScaled: item.qtyScaled,
                catalogPricePaise: item.catalogPricePaise,
                appliedPricePaise: item.appliedPricePaise,
                priceOverrideApprovalId: Value(item.priceOverrideApprovalId),
                lineTotalPaise: item.lineTotalPaise,
              ),
            );

        // Atomic FIFO deduction from BAR_STORE via shared InventoryRepository.
        final allocs = await _inventory.deductFifoStockInTx(
          inventoryItemId: item.barItem.inventoryItemId,
          locationId: barStore.id,
          requiredQtyScaled: item.qtyScaled,
          movementType: 'BAR_SALE',
          sourceType: 'BAR_SALE',
          sourceId: saleId,
          actorUserId: soldByUserId,
          operationalDate: today,
        );

        for (final alloc in allocs) {
          await _db.into(_db.barSaleBatchAllocations).insert(
                BarSaleBatchAllocationsCompanion.insert(
                  id: _uuid.v4(),
                  barSaleItemId: saleItemId,
                  batchId: alloc.batchId,
                  allocatedQtyScaled: alloc.qtyScaled,
                  unitCostPaise: alloc.unitCostPaise,
                ),
              );
        }
      }

      if (discountPaise > 0) {
        if (superAdminApproverId == null) {
          throw StateError('Discount requires Super Admin approval.');
        }
        await _requireActiveSuperAdmin(superAdminApproverId);
        final discAppId = _uuid.v4();
        await _db.into(_db.approvalRequests).insert(
              ApprovalRequestsCompanion.insert(
                id: discAppId,
                actionType: 'BAR_DISCOUNT',
                sourceType: 'BAR_SALE',
                sourceId: saleId,
                requestedBy: soldByUserId,
                requestedAt: now,
                requestReason: discountReason?.trim() ?? 'Bar discount',
                status: const Value('APPROVED'),
                decidedBy: Value(superAdminApproverId),
                decidedAt: Value(now),
                decisionReason: Value(discountReason?.trim() ?? 'Approved'),
              ),
            );
        await _db.into(_db.barTransactionDiscounts).insert(
              BarTransactionDiscountsCompanion.insert(
                id: _uuid.v4(),
                barSaleId: saleId,
                discountPaise: discountPaise,
                reason: discountReason?.trim() ?? 'Bar discount',
                approvalRequestId: Value(discAppId),
                appliedBy: soldByUserId,
                appliedAt: now,
              ),
            );
      }

      if (directPaidSum > 0) {
        // Route direct Bar split payments through the central PaymentRepository.
        await _payments.postPaymentInTx(
          payerType: memberId != null ? 'MEMBER' : 'WALK_IN',
          memberId: memberId,
          lines: directPayments
              .map(
                (p) => PaymentLineInput(
                  paymentMethodCode: p.paymentMethodCode,
                  amountPaise: p.amountPaise,
                  referenceNo: p.referenceNo,
                ),
              )
              .toList(),
          allocations: [
            (
              targetType: 'BAR_SALE',
              targetId: saleId,
              amountPaise: directPaidSum,
            ),
          ],
          paymentDate: today,
          receivedByUserId: soldByUserId,
        );
      }

      if (memberAccountPaise > 0 && saleType == 'STANDARD') {
        final coaAccounts = await _db.select(_db.chartOfAccounts).get();
        if (coaAccounts.isNotEmpty) {
          await _accounting.postMappedEventInTx(
            eventCode: 'BAR_SALE_MEMBER_ACCOUNT',
            entryDate: today,
            amountPaise: memberAccountPaise,
            narration: 'Bar Member Account sale $txNo',
            postedByUserId: soldByUserId,
            sourceType: 'BAR_SALE_MEMBER_ACCT',
            sourceId: saleId,
            memberId: memberId,
          );
        }
      }

      if (saleType == 'COMPLIMENTARY') {
        final compAppId = _uuid.v4();
        await _db.into(_db.approvalRequests).insert(
              ApprovalRequestsCompanion.insert(
                id: compAppId,
                actionType: 'BAR_COMPLIMENTARY',
                sourceType: 'BAR_SALE',
                sourceId: saleId,
                requestedBy: soldByUserId,
                requestedAt: now,
                requestReason: complimentaryReason!.trim(),
                status: const Value('APPROVED'),
                decidedBy: Value(superAdminApproverId!),
                decidedAt: Value(now),
                decisionReason: Value(complimentaryReason.trim()),
              ),
            );
        await _db.into(_db.barComplimentaryRecords).insert(
              BarComplimentaryRecordsCompanion.insert(
                id: _uuid.v4(),
                barSaleId: saleId,
                recipientName: complimentaryRecipient ?? customerName ?? 'Guest',
                estimatedValuePaise: subtotalPaise,
                reason: complimentaryReason.trim(),
                approvalRequestId: compAppId,
                authorizedBy: superAdminApproverId,
                authorizedAt: now,
              ),
            );
      }

      await _audit.logEvent(
        eventType: 'BAR_SALE_POSTED',
        entityType: 'BAR_SALE',
        entityId: saleId,
        actorUserId: soldByUserId,
        summary: 'Posted bar sale $txNo ($saleType, total $totalPaise paise).',
        createdAt: now,
      );
    });

    return saleId;
  }

  Future<String> reverseBarSaleItem({
    required String barSaleId,
    required String barSaleItemId,
    required int reverseQtyScaled,
    required int reversalAmountPaise,
    int memberAccountReductionPaise = 0,
    int directRefundPaise = 0,
    bool restoreStock = false,
    bool inspectionPassed = true,
    required String reason,
    required String superAdminApproverId,
    required String actorUserId,
  }) async {
    if (reverseQtyScaled <= 0) {
      throw ArgumentError('Reversal quantity must be positive.');
    }
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reversal reason is required.');
    }

    final reversalId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(superAdminApproverId);

      final sale = await (_db.select(_db.barSales)
            ..where((s) => s.id.equals(barSaleId)))
          .getSingle();
      final saleItem = await (_db.select(_db.barSaleItems)
            ..where((i) => i.id.equals(barSaleItemId)))
          .getSingle();
      final barItem = await (_db.select(_db.barItems)
            ..where((b) => b.id.equals(saleItem.barItemId)))
          .getSingle();

      if (saleItem.reversedQtyScaled + reverseQtyScaled >
          saleItem.quantityScaled) {
        throw StateError('Cumulative reversed quantity exceeds sold quantity.');
      }

      final approvalId = _uuid.v4();
      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'BAR_REVERSAL',
              sourceType: 'BAR_SALE',
              sourceId: barSaleId,
              requestedBy: actorUserId,
              requestedAt: now,
              requestReason: reason.trim(),
              status: const Value('APPROVED'),
              decidedBy: Value(superAdminApproverId),
              decidedAt: Value(now),
              decisionReason: Value(reason.trim()),
            ),
          );

      String? inspectionId;
      var actuallyRestore = false;
      if (restoreStock && barItem.isReusableOnReversal) {
        final qiNo = await _sequences.nextCode('QI', defaultPadLength: 6);
        inspectionId = _uuid.v4();
        await _db.into(_db.qualityInspections).insert(
              QualityInspectionsCompanion.insert(
                id: inspectionId,
                inspectionNo: qiNo,
                sourceType: 'BAR_REVERSAL',
                sourceId: reversalId,
                status: inspectionPassed ? 'PASSED' : 'FAILED',
                remarks: Value(reason.trim()),
                inspectedBy: superAdminApproverId,
                inspectedAt: now,
              ),
            );
        if (inspectionPassed) {
          actuallyRestore = true;
          final barStore = await (_db.select(_db.storageLocations)
                ..where((l) => l.code.equals('BAR_STORE')))
              .getSingle();
          final origAlloc = await (_db.select(_db.barSaleBatchAllocations)
                ..where((a) => a.barSaleItemId.equals(barSaleItemId))
                ..limit(1))
              .getSingle();
          final origBatch = await (_db.select(_db.inventoryBatches)
                ..where((b) => b.id.equals(origAlloc.batchId)))
              .getSingle();

          await _inventory.creditNewBatchInTx(
            inventoryItemId: barItem.inventoryItemId,
            locationId: barStore.id,
            parentBatchId: origBatch.id,
            batchNumber: '${origBatch.batchNumber}-REV',
            expiryDate: origBatch.expiryDate,
            qtyScaled: reverseQtyScaled,
            unitCostPaise: origAlloc.unitCostPaise,
            movementType: 'BAR_REVERSAL',
            sourceType: 'BAR_REVERSAL',
            sourceId: reversalId,
            actorUserId: actorUserId,
          );
        }
      }

      final revNo = await _sequences.nextCode('BREV', defaultPadLength: 6);
      await _db.into(_db.barTransactionReversals).insert(
            BarTransactionReversalsCompanion.insert(
              id: reversalId,
              reversalNo: revNo,
              barSaleId: barSaleId,
              barSaleItemId: barSaleItemId,
              reversedQtyScaled: reverseQtyScaled,
              reversalAmountPaise: reversalAmountPaise,
              memberAccountReductionPaise: Value(memberAccountReductionPaise),
              directRefundPaise: Value(directRefundPaise),
              restoreStock: Value(actuallyRestore),
              qualityInspectionId: Value(inspectionId),
              reason: reason.trim(),
              approvalRequestId: approvalId,
              reversedBy: actorUserId,
              reversedAt: now,
            ),
          );

      await (_db.update(_db.barSaleItems)
            ..where((i) => i.id.equals(barSaleItemId)))
          .write(
        BarSaleItemsCompanion(
          reversedQtyScaled:
              Value(saleItem.reversedQtyScaled + reverseQtyScaled),
        ),
      );

      final allItems = await (_db.select(_db.barSaleItems)
            ..where((i) => i.barSaleId.equals(barSaleId)))
          .get();
      final allReversed =
          allItems.every((i) => i.reversedQtyScaled >= i.quantityScaled);

      await (_db.update(_db.barSales)..where((s) => s.id.equals(barSaleId)))
          .write(
        BarSalesCompanion(
          status: Value(allReversed ? 'REVERSED' : 'PARTIALLY_REVERSED'),
          memberAccountPaise: Value(
            (sale.memberAccountPaise - memberAccountReductionPaise)
                .clamp(0, sale.memberAccountPaise),
          ),
        ),
      );

      await _audit.logEvent(
        eventType: 'BAR_SALE_REVERSED',
        entityType: 'BAR_SALE',
        entityId: barSaleId,
        actorUserId: actorUserId,
        summary: 'Reversed $revNo for ${sale.transactionNo} (restore=$actuallyRestore).',
        reason: reason.trim(),
        createdAt: now,
      );
    });

    return reversalId;
  }

  Future<BarCashReconciliationView> reconcileDailyCash({
    required String reconciliationDate,
    required int actualCashPaise,
    String? discrepancyReason,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    final id = _uuid.v4();

    // Sum cash from central payment_lines allocated to BAR_SALE on reconciliationDate.
    final cashMethod = await (_db.select(_db.paymentMethods)
          ..where((m) => m.code.equals('CASH')))
        .getSingle();
    final centralPayments = await (_db.select(_db.payments)
          ..where((p) =>
              p.paymentDate.equals(reconciliationDate) &
              p.status.equals('POSTED')))
        .get();
    final centralPayIds = centralPayments.map((p) => p.id).toSet();
    final centralAllocs = await (_db.select(_db.paymentAllocations)
          ..where((a) => a.targetType.equals('BAR_SALE')))
        .get();
    final barCentralPayIds = centralAllocs
        .where((a) => centralPayIds.contains(a.paymentId))
        .map((a) => a.paymentId)
        .toSet();
    final centralLines = await _db.select(_db.paymentLines).get();
    final cashIn = centralLines
        .where(
          (l) =>
              barCentralPayIds.contains(l.paymentId) &&
              l.paymentMethodId == cashMethod.id,
        )
        .fold<int>(0, (s, l) => s + l.amountPaise);

    final sales = await (_db.select(_db.barSales)
          ..where((s) => s.saleDate.equals(reconciliationDate)))
        .get();
    final saleIds = sales.map((s) => s.id).toSet();
    final reversals = await _db.select(_db.barTransactionReversals).get();
    final cashOut = reversals
        .where((r) => saleIds.contains(r.barSaleId))
        .fold<int>(0, (s, r) => s + r.directRefundPaise);

    final expectedCash = cashIn - cashOut;
    final variance = actualCashPaise - expectedCash;

    await _db.into(_db.barCashReconciliations).insert(
          BarCashReconciliationsCompanion.insert(
            id: id,
            reconciliationDate: reconciliationDate,
            expectedCashPaise: expectedCash,
            actualCashPaise: actualCashPaise,
            variancePaise: variance,
            discrepancyReason: Value(discrepancyReason?.trim()),
            reconciledBy: actorUserId,
            reconciledAt: now,
          ),
        );

    return BarCashReconciliationView(
      id: id,
      reconciliationDate: reconciliationDate,
      expectedCashPaise: expectedCash,
      actualCashPaise: actualCashPaise,
      variancePaise: variance,
      discrepancyReason: discrepancyReason?.trim(),
      reconciledAt: now,
    );
  }

  Future<List<BarItemView>> listBarItemsView() async {
    final items = await (_db.select(_db.barItems)
          ..orderBy([(i) => OrderingTerm.asc(i.name)]))
        .get();
    final cats = await _db.select(_db.barCategories).get();
    final catMap = {for (final c in cats) c.id: c.name};
    final units = await _db.select(_db.units).get();
    final unitMap = {for (final u in units) u.id: u.code};
    final prices = await (_db.select(_db.barItemPrices)
          ..orderBy([(p) => OrderingTerm.desc(p.effectiveFromDate)]))
        .get();
    final barStore = await (_db.select(_db.storageLocations)
          ..where((l) => l.code.equals('BAR_STORE')))
        .getSingle();
    final batches = await (_db.select(_db.inventoryBatches)
          ..where((b) =>
              b.locationId.equals(barStore.id) &
              b.batchStatus.equals('AVAILABLE')))
        .get();

    return items.map((i) {
      final latestPrice = prices
          .where((p) => p.barItemId == i.id)
          .firstOrNull
          ?.sellingPricePaise ??
          0;
      final stock = batches
          .where((b) => b.inventoryItemId == i.inventoryItemId)
          .fold<int>(0, (s, b) => s + b.remainingQtyScaled);
      return BarItemView(
        id: i.id,
        itemCode: i.itemCode,
        name: i.name,
        categoryName: catMap[i.categoryId] ?? '',
        inventoryItemId: i.inventoryItemId,
        unitCode: unitMap[i.baseUnitId] ?? '',
        currentPricePaise: latestPrice,
        barStoreStockScaled: stock,
        isReusableOnReversal: i.isReusableOnReversal,
        isActive: i.isActive,
      );
    }).toList();
  }

  Future<List<BarSaleView>> listBarSalesView() async {
    final sales = await (_db.select(_db.barSales)
          ..orderBy([(s) => OrderingTerm.desc(s.soldAt)]))
        .get();
    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m.fullName};

    return sales.map((s) {
      return BarSaleView(
        id: s.id,
        transactionNo: s.transactionNo,
        saleType: s.saleType,
        memberId: s.memberId,
        memberName: s.memberId != null ? memberMap[s.memberId] : null,
        customerName: s.customerName,
        subtotalPaise: s.subtotalPaise,
        discountPaise: s.discountPaise,
        totalPaise: s.totalPaise,
        directPaymentTargetPaise: s.directPaymentTargetPaise,
        memberAccountPaise: s.memberAccountPaise,
        status: s.status,
        saleDate: s.saleDate,
        soldAt: s.soldAt,
      );
    }).toList();
  }
}
