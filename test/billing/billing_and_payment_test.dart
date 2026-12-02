import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/features/attendance/data/attendance_repository.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/bar/data/bar_repository.dart';
import 'package:armess_app/features/bar/domain/bar_models.dart';
import 'package:armess_app/features/billing/data/billing_repository.dart';
import 'package:armess_app/features/guests/data/guest_repository.dart';
import 'package:armess_app/features/inventory/data/inventory_repository.dart';
import 'package:armess_app/features/members/data/member_repository.dart';
import 'package:armess_app/features/payments/data/payment_repository.dart';
import 'package:armess_app/features/payments/data/receipt_export_service.dart';
import 'package:armess_app/features/payments/domain/payment_models.dart';
import 'package:drift/drift.dart' show Value;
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
  late MemberRepository memberRepo;
  late GuestRepository guestRepo;
  late AttendanceRepository attendanceRepo;
  late InventoryRepository invRepo;
  late BarRepository barRepo;
  late PaymentRepository payRepo;
  late BillingRepository billRepo;
  late String superAdminId;
  late String adminId;
  late String officerCatId;
  late String memberId;
  late String memberQr;
  late String lunchMealId;
  late String barItemId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    final crypto = CryptoService(keyStore: _TestKeyStore());
    authRepo = AuthRepository(db);
    memberRepo = MemberRepository(db, cryptoService: crypto);
    guestRepo = GuestRepository(db, cryptoService: crypto);
    attendanceRepo = AttendanceRepository(db, guestRepository: guestRepo);
    invRepo = InventoryRepository(db);
    payRepo = PaymentRepository(db);
    barRepo = BarRepository(
      db,
      inventoryRepository: invRepo,
      paymentRepository: payRepo,
    );
    billRepo = BillingRepository(db, paymentRepository: payRepo);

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

    final cats = await memberRepo.listCategories();
    officerCatId = cats.firstWhere((c) => c.code == 'OFFICER').id;
    // Set fixed monthly charge ₹3000 (300000 paise) for pro-rata verification
    await (db.update(db.memberCategories)
          ..where((c) => c.id.equals(officerCatId)))
        .write(
      const MemberCategoriesCompanion(fixedMonthlyChargePaise: Value(300000)),
    );

    // Mid-month joining on 2026-11-16 (15 active days out of 30 in November -> ₹1500)
    memberId = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Maj.Vikram Rathore',
      categoryId: officerCatId,
      joiningDate: '2026-11-16',
    );
    memberQr = (await memberRepo.getMemberDetail(memberId))!.activeQr!.qrPayload;

    final meals = await guestRepo.listMealTypes();
    lunchMealId = meals.firstWhere((m) => m.code == 'LUNCH').id;

    final invCats = await db.select(db.inventoryCategories).get();
    final otherCat = invCats.firstWhere((c) => c.code == 'OTHER').id;
    final units = await db.select(db.units).get();
    final btlUnit = units.firstWhere((u) => u.code == 'BTL').id;
    final locs = await db.select(db.storageLocations).get();
    final barStore = locs.firstWhere((l) => l.code == 'BAR_STORE').id;
    final invItem = await invRepo.createInventoryItem(
      name: 'Cola',
      categoryId: otherCat,
      baseUnitId: btlUnit,
      defaultLocationId: barStore,
    );
    await db.transaction(
      () => invRepo.creditNewBatchInTx(
        inventoryItemId: invItem,
        locationId: barStore,
        batchNumber: 'C1',
        qtyScaled: 100000,
        unitCostPaise: 4000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'g1',
        actorUserId: adminId,
      ),
    );
    final barCats = await barRepo.listCategories();
    barItemId = await barRepo.createBarItem(
      name: 'Cola',
      categoryId: barCats.first.id,
      inventoryItemId: invItem,
      baseUnitId: btlUnit,
      initialSellingPricePaise: 5000, // ₹50
      effectiveFromDate: '2026-01-01',
      actorUserId: adminId,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('generates pro-rata monthly bill with meal, multi-month guest, and bar charges once',
      () async {
    // 1. Member lunch on 2026-11-20 (₹90 = 9000 paise)
    final novSessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-20',
      actorUserId: adminId,
    );
    await attendanceRepo.scanQrForAttendance(
      rawQrToken: memberQr,
      mealSessionId: novSessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id,
      recordedByUserId: adminId,
    );

    // 2. Multi-month guest visit (2026-11-30 to 2026-12-01) -> 1 meal in Nov, 1 meal in Dec
    final visitId = await guestRepo.createGuestVisit(
      createdByUserId: adminId,
      guestType: 'TEMPORARY',
      guestName: 'Guest Multi',
      sponsorMemberId: memberId,
      visitStartDate: '2026-11-30',
      visitEndDate: '2026-12-01',
      billingMode: 'SPONSOR_BILL',
      mealTypeIds: [lunchMealId],
    );
    final guestQr = (await guestRepo.getVisitQrPayload(visitId))!;

    final nov30Sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    await attendanceRepo.scanQrForAttendance(
      rawQrToken: guestQr,
      mealSessionId:
          nov30Sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id,
      recordedByUserId: adminId,
    );

    final dec01Sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-12-01',
      actorUserId: adminId,
    );
    await attendanceRepo.scanQrForAttendance(
      rawQrToken: guestQr,
      mealSessionId:
          dec01Sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id,
      recordedByUserId: adminId,
    );

    // 3. Bar Member Account sale on 2026-11-25 (2 x ₹50 = ₹100 = 10000 paise)
    await barRepo.createBarSale(
      soldByUserId: adminId,
      saleType: 'STANDARD',
      memberId: memberId,
      items: [BarSaleItemInput(barItemId: barItemId, quantityScaled: 20000)],
      memberAccountPaise: 10000,
      operationalDate: '2026-11-25',
    );

    // Generate Nov 2026 bill:
    // Fixed pro-rata: 15/30 * 300000 = 150000
    // Member Meal: 9000
    // Guest Meal (Nov 30 only): 13000
    // Bar: 10000
    // Total = 182000 paise (₹1820.00)
    final novBillIds = await billRepo.generateDraftBillsForMonth(
      periodMonth: '2026-11',
      actorUserId: adminId,
    );
    expect(novBillIds.length, 1);

    final novBill =
        (await billRepo.listBills(periodMonth: '2026-11')).single;
    expect(novBill.netPayablePaise, 182000);

    // Finalise Nov bill
    await billRepo.finaliseBill(billId: novBill.id, actorUserId: adminId);

    // Overpay Nov bill by ₹500 -> ₹500 (50000 paise) credited to member advance!
    final payId = await payRepo.postMemberPayment(
      memberId: memberId,
      lines: const [
        PaymentLineInput(paymentMethodCode: 'CASH', amountPaise: 100000),
        PaymentLineInput(
          paymentMethodCode: 'ONLINE',
          amountPaise: 132000,
          referenceNo: 'UPI-8899',
        ),
      ],
      paymentDate: '2026-11-30',
      receivedByUserId: adminId,
    );

    expect(await payRepo.getMemberAdvanceBalance(memberId), 50000);

    // Receipt PDF & reprint
    final paymentView = (await payRepo.listPayments()).single;
    expect(paymentView.receiptNo, 'RCP000001');
    final pdf = await ReceiptExportService.buildPaymentReceiptPdf(paymentView);
    expect(pdf.isNotEmpty, isTrue);
    final reprintCount = await payRepo.recordReceiptReprint(payId);
    expect(reprintCount, 2);

    // Generate Dec 2026 bill:
    // Fixed full month: 300000 + Dec 1 Guest Meal: 13000 = 313000
    // On finalisation, ₹500 (50000) advance is auto-applied via FIFO!
    final decBillIds = await billRepo.generateDraftBillsForMonth(
      periodMonth: '2026-12',
      actorUserId: adminId,
    );
    final applied = await billRepo.finaliseBill(
      billId: decBillIds.single,
      actorUserId: adminId,
    );
    expect(applied, 50000);
    expect(await payRepo.getMemberAdvanceBalance(memberId), 0);

    final decBill =
        (await billRepo.listBills(periodMonth: '2026-12')).single;
    expect(decBill.netPayablePaise, 313000);
    expect(decBill.paidAmountPaise, 50000);
    expect(decBill.outstandingPaise, 263000);
  });

  test('supports partial/full refunds and prevents over-refunding', () async {
    final billIds = await billRepo.generateDraftBillsForMonth(
      periodMonth: '2026-11',
      actorUserId: adminId,
    );
    await billRepo.finaliseBill(billId: billIds.single, actorUserId: adminId);

    final payId = await payRepo.postMemberPayment(
      memberId: memberId,
      lines: const [
        PaymentLineInput(paymentMethodCode: 'CASH', amountPaise: 200000),
      ],
      paymentDate: '2026-11-30',
      receivedByUserId: adminId,
    );

    // Partial refund ₹200 (20000)
    await payRepo.issueRefund(
      payerType: 'MEMBER',
      memberId: memberId,
      sourcePaymentId: payId,
      paymentMethodCode: 'CASH',
      amountPaise: 20000,
      reason: 'Excess cash returned',
      superAdminApproverId: superAdminId,
      actorUserId: adminId,
    );

    // Over-refund exceeding remaining 180000 must fail
    await expectLater(
      payRepo.issueRefund(
        payerType: 'MEMBER',
        memberId: memberId,
        sourcePaymentId: payId,
        paymentMethodCode: 'CASH',
        amountPaise: 190000,
        reason: 'Too much',
        superAdminApproverId: superAdminId,
        actorUserId: adminId,
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}
