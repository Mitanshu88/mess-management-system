import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/attendance/data/attendance_repository.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/guests/data/guest_repository.dart';
import 'package:armess_app/features/inventory/data/inventory_repository.dart';
import 'package:armess_app/features/inventory/domain/inventory_models.dart';
import 'package:armess_app/features/kitchen/data/kitchen_repository.dart';
import 'package:armess_app/features/kitchen/domain/kitchen_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late InventoryRepository invRepo;
  late KitchenRepository kitchenRepo;
  late AttendanceRepository attendanceRepo;
  late GuestRepository guestRepo;
  late String superAdminId;
  late String adminId;
  late String riceCatId;
  late String kgUnitId;
  late String mainLocId;
  late String kitchenLocId;
  late String riceItemId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    authRepo = AuthRepository(db);
    invRepo = InventoryRepository(db);
    kitchenRepo = KitchenRepository(db, inventoryRepository: invRepo);
    attendanceRepo = AttendanceRepository(db);
    guestRepo = GuestRepository(db);

    await DatabaseSeeder.seedInitialData(db);
    await authRepo.createInitialSuperAdmin(
      loginId: 'root.admin',
      fullName: 'Root Admin',
      password: 'StrongPass1!',
    );
    final superLogin = await authRepo.authenticate(
      loginId: 'root.admin',
      password: 'StrongPass1!',
    );
    superAdminId = superLogin.userId!;

    adminId = await authRepo.createAdmin(
      createdByUserId: superAdminId,
      loginId: 'mess.admin',
      fullName: 'Mess Admin',
      password: 'StrongPass1!',
      requirePasswordChange: false,
    );

    final cats = await db.select(db.inventoryCategories).get();
    riceCatId = cats.firstWhere((c) => c.code == 'RICE_GRAINS').id;
    final units = await db.select(db.units).get();
    kgUnitId = units.firstWhere((u) => u.code == 'KG').id;
    final locs = await db.select(db.storageLocations).get();
    mainLocId = locs.firstWhere((l) => l.code == 'MAIN_GROCERY').id;
    kitchenLocId = locs.firstWhere((l) => l.code == 'KITCHEN_STORE').id;

    riceItemId = await invRepo.createInventoryItem(
      name: 'Basmati Rice',
      categoryId: riceCatId,
      baseUnitId: kgUnitId,
      defaultLocationId: mainLocId,
      reorderLevelScaled: 50000, // 5 kg
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('PO, maker-checker approval, partial GRN with inspection, and supplier invoice',
      () async {
    final supId = await invRepo.createSupplier(
      createdByUserId: adminId,
      name: 'Annapurna Traders',
      mobileNumber: '9876500010',
    );
    final sups = await db.select(db.suppliers).get();
    expect(sups.single.supplierCode, 'SUP0001');

    final poId = await invRepo.createPurchaseOrder(
      supplierId: supId,
      orderDate: '2026-11-30',
      items: [
        PoItemInput(
          inventoryItemId: riceItemId,
          unitId: kgUnitId,
          orderedQtyScaled: 200000, // 20 kg
          unitPricePaise: 10000, // ₹100/kg
        ),
      ],
      createdByUserId: adminId,
    );

    await invRepo.submitPurchaseOrderForApproval(
      poId: poId,
      requestedByUserId: adminId,
    );

    // Maker-checker blocks self-approval
    await expectLater(
      invRepo.decidePurchaseOrder(
        poId: poId,
        decidedByUserId: adminId,
        approve: true,
        reason: 'Self approve',
      ),
      throwsA(isA<StateError>()),
    );

    await invRepo.decidePurchaseOrder(
      poId: poId,
      decidedByUserId: superAdminId,
      approve: true,
      reason: 'Approved',
    );

    final poItem = (await db.select(db.purchaseOrderItems).get()).single;
    final grnId = await invRepo.receiveGoodsWithInspection(
      poId: poId,
      locationId: mainLocId,
      receivedDate: '2026-11-30',
      lines: [
        GrnLineInput(
          poItemId: poItem.id,
          deliveredQtyScaled: 120000, // 12 kg delivered
          acceptedQtyScaled: 100000, // 10 kg accepted
          damagedQtyScaled: 20000, // 2 kg damaged
          batchNumber: 'BATCH-001',
          expiryDate: '2027-12-31',
        ),
      ],
      actorUserId: adminId,
    );

    final po = (await db.select(db.purchaseOrders).get()).single;
    expect(po.status, 'PARTIALLY_RECEIVED');

    final grnItem = (await db.select(db.goodsReceiptItems).get()).single;
    final invId = await invRepo.createSupplierInvoice(
      supplierId: supId,
      goodsReceiptId: grnId,
      invoiceNo: 'INV-AT-01',
      invoiceDate: '2026-11-30',
      dueDate: '2026-12-15',
      lines: [
        (
          poItemId: poItem.id,
          grnItemId: grnItem.id,
          inventoryItemId: riceItemId,
          qtyScaled: 100000,
          unitPricePaise: 10000,
          taxAmountPaise: 0,
        ),
      ],
      createdByUserId: adminId,
    );

    await invRepo.recordSupplierPayment(
      supplierId: supId,
      paymentMethodCode: 'BANK_TRANSFER',
      paymentDate: '2026-11-30',
      amountPaise: 60000,
      invoiceAllocationsPaise: {invId: 60000},
      paidByUserId: adminId,
    );

    final supInv = (await db.select(db.supplierInvoices).get()).single;
    expect(supInv.status, 'PARTIALLY_PAID');
    expect(supInv.paidAmountPaise, 60000);
    expect(await invRepo.reconcileBatchLedgerBalances(), isTrue);
  });

  test('FIFO excludes expired/damaged batches and prevents negative stock',
      () async {
    await db.transaction(() async {
      // Expired batch (must be excluded)
      await invRepo.creditNewBatchInTx(
        inventoryItemId: riceItemId,
        locationId: mainLocId,
        batchNumber: 'EXP-01',
        expiryDate: '2026-01-01',
        qtyScaled: 50000,
        unitCostPaise: 8000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'src-1',
        actorUserId: adminId,
      );
      // Damaged batch (must be excluded)
      await invRepo.creditNewBatchInTx(
        inventoryItemId: riceItemId,
        locationId: mainLocId,
        batchNumber: 'DMG-01',
        batchStatus: 'DAMAGED',
        qtyScaled: 50000,
        unitCostPaise: 8000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'src-2',
        actorUserId: adminId,
      );
      // Valid batch 1 (older)
      await invRepo.creditNewBatchInTx(
        inventoryItemId: riceItemId,
        locationId: mainLocId,
        batchNumber: 'GOOD-01',
        expiryDate: '2027-06-01',
        qtyScaled: 30000, // 3 kg
        unitCostPaise: 9000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'src-3',
        actorUserId: adminId,
      );
      // Valid batch 2 (newer)
      await invRepo.creditNewBatchInTx(
        inventoryItemId: riceItemId,
        locationId: mainLocId,
        batchNumber: 'GOOD-02',
        expiryDate: '2027-12-01',
        qtyScaled: 40000, // 4 kg
        unitCostPaise: 11000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'src-4',
        actorUserId: adminId,
      );
    });

    // Attempting to deduct 8 kg (only 7 kg usable) must fail
    await expectLater(
      db.transaction(
        () => invRepo.deductFifoStockInTx(
          inventoryItemId: riceItemId,
          locationId: mainLocId,
          requiredQtyScaled: 80000,
          movementType: 'ISSUE',
          sourceType: 'STOCK_ISSUE',
          sourceId: 'iss-fail',
          actorUserId: adminId,
          operationalDate: '2026-11-30',
        ),
      ),
      throwsA(isA<InsufficientStockException>()),
    );

    // Deducting 5 kg takes 3 kg from GOOD-01 and 2 kg from GOOD-02
    final allocs = await db.transaction(
      () => invRepo.deductFifoStockInTx(
        inventoryItemId: riceItemId,
        locationId: mainLocId,
        requiredQtyScaled: 50000,
        movementType: 'ISSUE',
        sourceType: 'STOCK_ISSUE',
        sourceId: 'iss-ok',
        actorUserId: adminId,
        operationalDate: '2026-11-30',
      ),
    );
    expect(allocs.length, 2);
    expect(allocs[0].qtyScaled, 30000);
    expect(allocs[1].qtyScaled, 20000);
    expect(await invRepo.reconcileBatchLedgerBalances(), isTrue);
  });

  test('partial transfer preserves batch lineage and integrates with Kitchen requisition & consumption',
      () async {
    final batchId = await db.transaction(
      () => invRepo.creditNewBatchInTx(
        inventoryItemId: riceItemId,
        locationId: mainLocId,
        batchNumber: 'MAIN-B1',
        expiryDate: '2027-12-31',
        qtyScaled: 200000, // 20 kg
        unitCostPaise: 10000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'grn-1',
        actorUserId: adminId,
      ),
    );

    // Partial transfer 10 kg from MAIN_GROCERY -> KITCHEN_STORE, receive 6 kg
    final trfId = await invRepo.dispatchTransfer(
      fromLocationId: mainLocId,
      toLocationId: kitchenLocId,
      itemQtyScaled: {riceItemId: 100000},
      dispatchedByUserId: adminId,
    );
    final trfItem = (await db.select(db.stockTransferItems).get()).single;
    await invRepo.receiveTransferWithInspection(
      stockTransferId: trfId,
      lines: [
        TransferReceiptLineInput(
          transferItemId: trfItem.id,
          sourceBatchId: batchId,
          acceptedQtyScaled: 60000, // 6 kg
        ),
      ],
      receivedByUserId: adminId,
    );
    final trf = (await db.select(db.stockTransfers).get()).single;
    expect(trf.status, 'PARTIALLY_RECEIVED');

    // Kitchen requisition for 4 kg more, approved & issued
    final reqId = await kitchenRepo.createKitchenRequisition(
      requestedByUserId: adminId,
      itemQtyScaled: {riceItemId: 40000},
      reason: 'Lunch prep',
    );
    await invRepo.approveAndIssueRequisition(
      requisitionId: reqId,
      approverUserId: superAdminId,
      reason: 'Approved',
    );

    // Kitchen confirmed consumption deducts from KITCHEN_STORE via stock_ledger
    final dishCats = await kitchenRepo.listDishCategories();
    final dishId = await kitchenRepo.createDishWithRecipe(
      createdByUserId: adminId,
      name: 'Plain Rice',
      categoryId: dishCats.first.id,
      servingQtyScaled: 100000,
      prepTimeMinutes: 20,
      instructions: 'Boil.',
      ingredients: [
        RecipeIngredientInput(
          inventoryItemId: riceItemId,
          unitId: kgUnitId,
          quantityScaled: 10000,
        ),
      ],
    );
    final dish = (await kitchenRepo.listDishes()).single;
    final meals = await guestRepo.listMealTypes();
    final lunchId = meals.firstWhere((m) => m.code == 'LUNCH').id;
    await kitchenRepo.setDailyMenuItem(
      menuDate: '2026-11-30',
      mealTypeId: lunchId,
      dishId: dishId,
      recipeId: dish.currentRecipeId,
      actorUserId: adminId,
    );
    final sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    final prepId = await kitchenRepo.generateEstimatedPreparation(
      mealSessionId: sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id,
      expectedHeadcount: 50, // 5 kg
      actorUserId: adminId,
    );

    await kitchenRepo.confirmPreparationConsumption(
      preparationId: prepId,
      actualConsumedByIngredientId: const {},
      actorUserId: adminId,
      deductFromKitchenStock: true,
    );

    final kitchenBatches = await (db.select(db.inventoryBatches)
          ..where((b) => b.locationId.equals(kitchenLocId)))
        .get();
    final kitchenRemaining =
        kitchenBatches.fold<int>(0, (s, b) => s + b.remainingQtyScaled);
    // 6 kg (transfer) + 4 kg (req issue) - 5 kg (confirmed consumption) = 5 kg (50000)
    expect(kitchenRemaining, 50000);
    expect(kitchenBatches.every((b) => b.parentBatchId == batchId), isTrue);
    expect(await invRepo.reconcileBatchLedgerBalances(), isTrue);
  });
}
