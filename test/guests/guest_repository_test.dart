import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/guests/data/guest_repository.dart';
import 'package:armess_app/features/guests/domain/guest_models.dart';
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
  late MemberRepository memberRepo;
  late GuestRepository guestRepo;
  late String superAdminId;
  late String adminId;
  late String sponsorMemberId;
  late String lunchMealId;
  late String dinnerMealId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    final crypto = CryptoService(keyStore: _TestKeyStore());
    authRepo = AuthRepository(db);
    memberRepo = MemberRepository(db, cryptoService: crypto);
    guestRepo = GuestRepository(db, cryptoService: crypto);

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
    final officerCat = cats.firstWhere((c) => c.code == 'OFFICER').id;

    sponsorMemberId = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Col. Arjun Rao',
      categoryId: officerCat,
      joiningDate: '2026-01-01',
    );

    final meals = await guestRepo.listMealTypes();
    lunchMealId = meals.firstWhere((m) => m.code == 'LUNCH').id;
    dinnerMealId = meals.firstWhere((m) => m.code == 'DINNER').id;
  });

  tearDown(() async {
    await db.close();
  });

  test('permanent guests get sequential GST codes and support temporary optional mobile',
      () async {
    final p1 = await guestRepo.createPermanentGuest(
      createdByUserId: adminId,
      fullName: 'Dr. Ramesh Iyer',
      mobileNumber: '9876500001',
      defaultSponsorMemberId: sponsorMemberId,
    );
    final p2 = await guestRepo.createPermanentGuest(
      createdByUserId: adminId,
      fullName: 'Prof. Meera Nair',
      mobileNumber: '9876500002',
    );

    final perms = await guestRepo.listPermanentGuests();
    expect(perms.length, 2);
    expect(perms[0].guestCode, 'GST0001');
    expect(perms[1].guestCode, 'GST0002');
    expect(perms[0].id, p1);
    expect(perms[1].id, p2);

    // Temporary guest without mobile number
    final visitId = await guestRepo.createGuestVisit(
      createdByUserId: adminId,
      guestType: 'TEMPORARY',
      guestName: 'One-Time Visitor',
      mobileNumber: null,
      sponsorMemberId: sponsorMemberId,
      visitStartDate: '2026-11-30',
      visitEndDate: '2026-12-01',
      billingMode: 'SPONSOR_BILL',
      mealTypeIds: [lunchMealId],
    );

    final visits = await guestRepo.listGuestVisits();
    expect(visits.single.id, visitId);
    expect(visits.single.mobileNumber, isNull);
  });

  test('enforces daily guest limits and allows Super Admin override with reason',
      () async {
    // Default maxDailyGuestsPerMember = 4
    for (var i = 1; i <= 4; i++) {
      await guestRepo.createGuestVisit(
        createdByUserId: adminId,
        guestType: 'TEMPORARY',
        guestName: 'Guest $i',
        sponsorMemberId: sponsorMemberId,
        visitStartDate: '2026-11-30',
        visitEndDate: '2026-11-30',
        billingMode: 'SPONSOR_BILL',
        mealTypeIds: [lunchMealId],
      );
    }

    // 5th guest without override fails
    await expectLater(
      guestRepo.createGuestVisit(
        createdByUserId: adminId,
        guestType: 'TEMPORARY',
        guestName: 'Guest 5',
        sponsorMemberId: sponsorMemberId,
        visitStartDate: '2026-11-30',
        visitEndDate: '2026-11-30',
        billingMode: 'SPONSOR_BILL',
        mealTypeIds: [lunchMealId],
      ),
      throwsA(isA<GuestLimitExceededException>()),
    );

    // 5th guest with Super Admin override succeeds and logs approval + audit
    final overrideVisitId = await guestRepo.createGuestVisit(
      createdByUserId: adminId,
      guestType: 'TEMPORARY',
      guestName: 'Guest 5',
      sponsorMemberId: sponsorMemberId,
      visitStartDate: '2026-11-30',
      visitEndDate: '2026-11-30',
      billingMode: 'SPONSOR_BILL',
      mealTypeIds: [lunchMealId],
      overrideBySuperAdminUserId: superAdminId,
      limitOverrideReason: 'Official delegation visit',
    );

    expect(overrideVisitId, isNotEmpty);
    final approvals = await db.select(db.approvalRequests).get();
    expect(approvals.length, 1);
    expect(approvals.single.actionType, 'GUEST_LIMIT_OVERRIDE');
    expect(approvals.single.status, 'APPROVED');
  });

  test('QR attendance validates session, prevents duplicates, rejects expiry/cancel, and bills separately',
      () async {
    final visitId = await guestRepo.createGuestVisit(
      createdByUserId: adminId,
      guestType: 'TEMPORARY',
      guestName: 'Inspector Roy',
      sponsorMemberId: sponsorMemberId,
      visitStartDate: '2026-11-30',
      visitEndDate: '2026-11-30',
      billingMode: 'SEPARATE_BILL',
      mealTypeIds: [lunchMealId],
    );

    final qrPayload = await guestRepo.getVisitQrPayload(visitId);
    expect(qrPayload, isNotNull);

    final lunchSessionId = await guestRepo.openMealSession(
      sessionDate: '2026-11-30',
      mealTypeId: lunchMealId,
      openedByUserId: adminId,
    );

    // Valid scan
    final attId = await guestRepo.recordGuestAttendanceByQr(
      rawQrToken: qrPayload!,
      mealSessionId: lunchSessionId,
      recordedByUserId: adminId,
    );
    expect(attId, isNotEmpty);

    // Duplicate scan rejected
    await expectLater(
      guestRepo.recordGuestAttendanceByQr(
        rawQrToken: qrPayload,
        mealSessionId: lunchSessionId,
        recordedByUserId: adminId,
      ),
      throwsA(isA<StateError>()),
    );

    // Unauthorized meal (dinner) rejected
    final dinnerSessionId = await guestRepo.openMealSession(
      sessionDate: '2026-11-30',
      mealTypeId: dinnerMealId,
      openedByUserId: adminId,
    );
    await expectLater(
      guestRepo.recordGuestAttendanceByQr(
        rawQrToken: qrPayload,
        mealSessionId: dinnerSessionId,
        recordedByUserId: adminId,
      ),
      throwsA(isA<StateError>()),
    );

    // Expired date rejected
    final nextDayLunch = await guestRepo.openMealSession(
      sessionDate: '2026-12-01',
      mealTypeId: lunchMealId,
      openedByUserId: adminId,
    );
    await expectLater(
      guestRepo.recordGuestAttendanceByQr(
        rawQrToken: qrPayload,
        mealSessionId: nextDayLunch,
        recordedByUserId: adminId,
      ),
      throwsA(isA<StateError>()),
    );

    // Separate invoice generation & partial payment
    final invoiceId = await guestRepo.generateGuestInvoice(
      guestVisitId: visitId,
      createdByUserId: adminId,
    );
    final invoices = await guestRepo.listGuestInvoices();
    expect(invoices.single.invoiceNo, 'GINV000001');
    expect(invoices.single.totalAmountPaise, 13000); // Default Lunch Guest Rate

    await guestRepo.recordGuestInvoicePayment(
      invoiceId: invoiceId,
      amountPaise: 5000,
      actorUserId: adminId,
    );
    final updatedInv = (await guestRepo.listGuestInvoices()).single;
    expect(updatedInv.paidAmountPaise, 5000);
    expect(updatedInv.outstandingPaise, 8000);

    // Cancel visit revokes QR
    await guestRepo.cancelGuestVisit(
      actorUserId: adminId,
      guestVisitId: visitId,
      reason: 'Departed early',
    );
    expect(await guestRepo.getVisitQrPayload(visitId), isNull);
  });
}
