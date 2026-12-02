import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/bar/data/bar_repository.dart';
import 'package:armess_app/features/bar/domain/bar_models.dart';
import 'package:armess_app/features/inventory/data/inventory_repository.dart';
import 'package:armess_app/features/members/data/member_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestKeyStore implements KeyMaterialStore {
  final Map<String, String> _keys = {};

  @override
  Future<String?> readKey(String keyName) async => _keys[keyName];

  @override
  Future<void> writeKey(String keyName, String base64Value) async {
    _keys[keyName] = base64Value;
  }
}

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late InventoryRepository invRepo;
  late MemberRepository memberRepo;
  late BarRepository barRepo;
  late String superAdminId;
  late String adminId;
  late String officerCatId;
  late String staffCatId;
  late String officerMemberId;
  late String staffMemberId;
  late String barStoreId;
  late String barItemId;
  late String reusableBarItemId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    final crypto = CryptoService(keyStore: _TestKeyStore());
    authRepo = AuthRepository(db);
    invRepo = InventoryRepository(db);
    memberRepo = MemberRepository(db, cryptoService: crypto);
    barRepo = BarRepository(db, inventoryRepository: invRepo);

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

    final memberCats = await memberRepo.listCategories();
    officerCatId = memberCats.firstWhere((c) => c.code == 'OFFICER').id;
    staffCatId = memberCats.firstWhere((c) => c.code == 'STAFF').id;

    officerMemberId = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Maj. Rohan Verma',
      categoryId: officerCatId,
      joiningDate: '2026-01-01',
    );
    staffMemberId = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Ramesh Kumar',
      categoryId: staffCatId,
      joiningDate: '2026-01-01',
    );

    final invCats = await db.select(db.inventoryCategories).get();
    final otherCat = invCats.firstWhere((c) => c.code == 'OTHER').id;
    final units = await db.select(db.units).get();
    final btlUnitId = units.firstWhere((u) => u.code == 'BTL').id;
    final locs = await db.select(db.storageLocations).get();
    barStoreId = locs.firstWhere((l) => l.code == 'BAR_STORE').id;

    final invItem1 = await invRepo.createInventoryItem(
      name: 'Craft Beverage',
      categoryId: otherCat,
      baseUnitId: btlUnitId,
      defaultLocationId: barStoreId,
    );
    final invItem2 = await invRepo.createInventoryItem(
      name: 'Sealed Reserve Bottle',
      categoryId: otherCat,
      baseUnitId: btlUnitId,
      defaultLocationId: barStoreId,
    );

    await db.transaction(() async {
      await invRepo.creditNewBatchInTx(
        inventoryItemId: invItem1,
        locationId: barStoreId,
        batchNumber: 'BAR-B1',
        qtyScaled: 100000, // 10 bottles
        unitCostPaise: 15000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'grn-b1',
        actorUserId: adminId,
      );
      await invRepo.creditNewBatchInTx(
        inventoryItemId: invItem2,
        locationId: barStoreId,
        batchNumber: 'BAR-B2',
        qtyScaled: 100000, // 10 bottles
        unitCostPaise: 50000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'grn-b2',
        actorUserId: adminId,
      );
    });

    final barCats = await barRepo.listCategories();
    barItemId = await barRepo.createBarItem(
      name: 'Craft Beverage',
      categoryId: barCats.first.id,
      inventoryItemId: invItem1,
      baseUnitId: btlUnitId,
      initialSellingPricePaise: 25000, // ₹250
      effectiveFromDate: '2026-01-01',
      isReusableOnReversal: false,
      actorUserId: adminId,
    );
    reusableBarItemId = await barRepo.createBarItem(
      name: 'Sealed Reserve Bottle',
      categoryId: barCats.first.id,
      inventoryItemId: invItem2,
      baseUnitId: btlUnitId,
      initialSellingPricePaise: 80000, // ₹800
      effectiveFromDate: '2026-01-01',
      isReusableOnReversal: true,
      actorUserId: adminId,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('supports split Cash+Online+Member Account sales, FIFO deduction, and eligibility rules',
      () async {
    await barRepo.setEligibilityRule(
      memberCategoryId: officerCatId,
      isEligible: true,
      maxOutstandingPaise: 200000,
      actorUserId: superAdminId,
    );
    await barRepo.setEligibilityRule(
      memberCategoryId: staffCatId,
      isEligible: false,
      maxOutstandingPaise: 0,
      actorUserId: superAdminId,
    );

    // Ineligible staff member blocked without Super Admin override
    await expectLater(
      barRepo.createBarSale(
        soldByUserId: adminId,
        saleType: 'STANDARD',
        memberId: staffMemberId,
        items: [
          BarSaleItemInput(barItemId: barItemId, quantityScaled: 10000),
        ],
        directPayments: const [
          BarPaymentSplitInput(paymentMethodCode: 'CASH', amountPaise: 25000),
        ],
        operationalDate: '2026-11-30',
      ),
      throwsA(isA<StateError>()),
    );

    // Eligible officer split payment: 2 bottles = ₹500 -> ₹200 Cash + ₹100 Online + ₹200 Member Account
    final saleId = await barRepo.createBarSale(
      soldByUserId: adminId,
      saleType: 'STANDARD',
      memberId: officerMemberId,
      items: [
        BarSaleItemInput(barItemId: barItemId, quantityScaled: 20000),
      ],
      memberAccountPaise: 20000,
      directPayments: const [
        BarPaymentSplitInput(paymentMethodCode: 'CASH', amountPaise: 20000),
        BarPaymentSplitInput(
          paymentMethodCode: 'ONLINE',
          amountPaise: 10000,
          referenceNo: 'UPI-1234',
        ),
      ],
      operationalDate: '2026-11-30',
    );

    final sales = await barRepo.listBarSalesView();
    expect(sales.single.id, saleId);
    expect(sales.single.transactionNo, 'BAR000001');
    expect(sales.single.directPaymentTargetPaise, 30000);
    expect(sales.single.memberAccountPaise, 20000);

    final itemsView = await barRepo.listBarItemsView();
    expect(
      itemsView.firstWhere((i) => i.id == barItemId).barStoreStockScaled,
      80000, // 10 - 2 = 8 bottles
    );
    expect(await invRepo.reconcileBatchLedgerBalances(), isTrue);
  });

  test('complimentary requires approval and partial reversal restores reusable stock after inspection',
      () async {
    // Complimentary without Super Admin fails
    await expectLater(
      barRepo.createBarSale(
        soldByUserId: adminId,
        saleType: 'COMPLIMENTARY',
        customerName: 'Chief Guest',
        items: [
          BarSaleItemInput(barItemId: barItemId, quantityScaled: 10000),
        ],
        operationalDate: '2026-11-30',
      ),
      throwsA(isA<StateError>()),
    );

    await barRepo.createBarSale(
      soldByUserId: adminId,
      saleType: 'COMPLIMENTARY',
      customerName: 'Chief Guest',
      items: [
        BarSaleItemInput(barItemId: barItemId, quantityScaled: 10000),
      ],
      complimentaryRecipient: 'Chief Guest',
      complimentaryReason: 'Mess Guest of Honour',
      superAdminApproverId: superAdminId,
      operationalDate: '2026-11-30',
    );

    // Sell 3 reusable bottles on Member Account (₹2400)
    final saleId = await barRepo.createBarSale(
      soldByUserId: adminId,
      saleType: 'STANDARD',
      memberId: officerMemberId,
      items: [
        BarSaleItemInput(barItemId: reusableBarItemId, quantityScaled: 30000),
      ],
      memberAccountPaise: 240000,
      operationalDate: '2026-11-30',
    );
    final saleItem = (await db.select(db.barSaleItems).get())
        .firstWhere((i) => i.barSaleId == saleId);

    // Partial reversal of 1 bottle with stock restoration & passing inspection
    await barRepo.reverseBarSaleItem(
      barSaleId: saleId,
      barSaleItemId: saleItem.id,
      reverseQtyScaled: 10000,
      reversalAmountPaise: 80000,
      memberAccountReductionPaise: 80000,
      restoreStock: true,
      inspectionPassed: true,
      reason: 'Unopened bottle returned',
      superAdminApproverId: superAdminId,
      actorUserId: adminId,
    );

    final updatedSale = (await barRepo.listBarSalesView())
        .firstWhere((s) => s.id == saleId);
    expect(updatedSale.status, 'PARTIALLY_REVERSED');
    expect(updatedSale.memberAccountPaise, 160000);

    // Reusable stock: 10 - 3 + 1 = 8 bottles (80000)
    final reusableView = (await barRepo.listBarItemsView())
        .firstWhere((i) => i.id == reusableBarItemId);
    expect(reusableView.barStoreStockScaled, 80000);

    // Reversing remaining 3 (exceeding 2 left) must fail
    await expectLater(
      barRepo.reverseBarSaleItem(
        barSaleId: saleId,
        barSaleItemId: saleItem.id,
        reverseQtyScaled: 30000,
        reversalAmountPaise: 240000,
        reason: 'Over-reversal',
        superAdminApproverId: superAdminId,
        actorUserId: adminId,
      ),
      throwsA(isA<StateError>()),
    );

    expect(await invRepo.reconcileBatchLedgerBalances(), isTrue);
  });

  test('daily cash reconciliation compares expected cash vs actual cash',
      () async {
    await barRepo.createBarSale(
      soldByUserId: adminId,
      saleType: 'STANDARD',
      customerName: 'Walk-in',
      items: [
        BarSaleItemInput(barItemId: barItemId, quantityScaled: 20000),
      ],
      directPayments: const [
        BarPaymentSplitInput(paymentMethodCode: 'CASH', amountPaise: 50000),
      ],
      operationalDate: '2026-11-30',
    );

    final rec = await barRepo.reconcileDailyCash(
      reconciliationDate: '2026-11-30',
      actualCashPaise: 49500,
      discrepancyReason: '₹5 rounding short',
      actorUserId: adminId,
    );

    expect(rec.expectedCashPaise, 50000);
    expect(rec.actualCashPaise, 49500);
    expect(rec.variancePaise, -500);
  });
}
