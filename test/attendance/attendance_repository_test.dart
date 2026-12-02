import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/features/attendance/data/attendance_export_service.dart';
import 'package:armess_app/features/attendance/data/attendance_repository.dart';
import 'package:armess_app/features/attendance/domain/attendance_models.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/guests/data/guest_repository.dart';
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
  late AttendanceRepository attendanceRepo;
  late String superAdminId;
  late String adminId;
  late String member1Id;
  late String member2Id;
  late String member1Qr;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    final crypto = CryptoService(keyStore: _TestKeyStore());
    authRepo = AuthRepository(db);
    memberRepo = MemberRepository(db, cryptoService: crypto);
    guestRepo = GuestRepository(db, cryptoService: crypto);
    attendanceRepo = AttendanceRepository(db, guestRepository: guestRepo);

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

    member1Id = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Maj. Karan Gill',
      categoryId: officerCat,
      joiningDate: '2026-01-01',
    );
    member2Id = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Capt. Neha Sharma',
      categoryId: officerCat,
      joiningDate: '2026-01-01',
    );

    member1Qr = (await memberRepo.getMemberDetail(member1Id))!.activeQr!.qrPayload;
  });

  tearDown(() async {
    await db.close();
  });

  test('prepares sessions, scans member QR, prevents duplicates and concurrent scans',
      () async {
    final sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    expect(sessions.length, 4);

    final lunchId =
        sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id;

    // Concurrent scan protection
    final results = await Future.wait([
      attendanceRepo.scanQrForAttendance(
        rawQrToken: member1Qr,
        mealSessionId: lunchId,
        recordedByUserId: adminId,
      ),
      attendanceRepo.scanQrForAttendance(
        rawQrToken: member1Qr,
        mealSessionId: lunchId,
        recordedByUserId: adminId,
      ),
    ]);

    expect(
      results.where((r) => r.outcome == ScanOutcome.success).length,
      1,
    );
    expect(
      results.where((r) => r.outcome == ScanOutcome.duplicate).length,
      1,
    );

    // Closed session rejects scans
    await attendanceRepo.closeMealSession(
      sessionId: lunchId,
      actorUserId: adminId,
    );

    final member2Qr =
        (await memberRepo.getMemberDetail(member2Id))!.activeQr!.qrPayload;
    final closedRes = await attendanceRepo.scanQrForAttendance(
      rawQrToken: member2Qr,
      mealSessionId: lunchId,
      recordedByUserId: adminId,
    );
    expect(closedRes.outcome, ScanOutcome.rejected);
  });

  test('replaced QR and inactive member are rejected', () async {
    final sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    final lunchId =
        sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id;

    // Replace QR invalidates old token
    final newQr = await memberRepo.replaceQrCredential(
      actorUserId: adminId,
      memberId: member1Id,
      reason: 'Card lost',
    );
    final oldScan = await attendanceRepo.scanQrForAttendance(
      rawQrToken: member1Qr,
      mealSessionId: lunchId,
      recordedByUserId: adminId,
    );
    expect(oldScan.outcome, ScanOutcome.rejected);

    // Deactivate member rejects new QR too
    await memberRepo.setMemberStatus(
      changedByUserId: adminId,
      memberId: member1Id,
      isActive: false,
      effectiveDate: '2026-11-30',
      reason: 'Leave',
    );
    final inactiveScan = await attendanceRepo.scanQrForAttendance(
      rawQrToken: newQr.qrPayload,
      mealSessionId: lunchId,
      recordedByUserId: adminId,
    );
    expect(inactiveScan.outcome, ScanOutcome.rejected);
  });

  test('Super Admin can ADD, CHANGE_SESSION, and VOID attendance; Admin is blocked',
      () async {
    final sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    final lunchId =
        sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id;
    final dinnerId =
        sessions.firstWhere((s) => s.mealTypeCode == 'DINNER').id;

    // Admin cannot perform corrections
    await expectLater(
      attendanceRepo.correctAttendance(
        superAdminUserId: adminId,
        action: 'ADD',
        memberId: member1Id,
        mealSessionId: lunchId,
        reason: 'Missed scan',
      ),
      throwsA(isA<StateError>()),
    );

    // Super Admin ADD
    await attendanceRepo.correctAttendance(
      superAdminUserId: superAdminId,
      action: 'ADD',
      memberId: member1Id,
      mealSessionId: lunchId,
      reason: 'Scanner offline during lunch',
    );

    var list = await attendanceRepo.listMemberAttendance(
      startDate: '2026-11-30',
      endDate: '2026-11-30',
    );
    expect(list.length, 1);
    final attId = list.single.id;

    // Super Admin CHANGE_SESSION
    await attendanceRepo.correctAttendance(
      superAdminUserId: superAdminId,
      action: 'CHANGE_SESSION',
      targetAttendanceId: attId,
      newMealSessionId: dinnerId,
      reason: 'Marked in wrong session',
    );

    list = await attendanceRepo.listMemberAttendance(
      startDate: '2026-11-30',
      endDate: '2026-11-30',
    );
    expect(list.single.mealSessionId, dinnerId);

    // Super Admin VOID
    await attendanceRepo.correctAttendance(
      superAdminUserId: superAdminId,
      action: 'VOID',
      targetAttendanceId: attId,
      reason: 'Member did not dine',
    );

    list = await attendanceRepo.listMemberAttendance(
      startDate: '2026-11-30',
      endDate: '2026-11-30',
    );
    expect(list.single.status, 'VOIDED');

    final corrections = await db.select(db.attendanceCorrections).get();
    expect(corrections.length, 3);
  });

  test('supports guest QR via unified scanner and generates dashboard + exports',
      () async {
    final sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    final lunch = sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH');

    final visitId = await guestRepo.createGuestVisit(
      createdByUserId: adminId,
      guestType: 'TEMPORARY',
      guestName: 'Guest Dev',
      sponsorMemberId: member1Id,
      visitStartDate: '2026-11-30',
      visitEndDate: '2026-11-30',
      billingMode: 'SPONSOR_BILL',
      mealTypeIds: [lunch.mealTypeId],
    );
    final guestQr = (await guestRepo.getVisitQrPayload(visitId))!;

    final guestRes = await attendanceRepo.scanQrForAttendance(
      rawQrToken: guestQr,
      mealSessionId: lunch.id,
      recordedByUserId: adminId,
    );
    expect(guestRes.isSuccess, isTrue);
    expect(guestRes.isGuest, isTrue);

    await attendanceRepo.scanQrForAttendance(
      rawQrToken: member1Qr,
      mealSessionId: lunch.id,
      recordedByUserId: adminId,
    );

    final dash = await attendanceRepo.getDailyDashboard('2026-11-30');
    expect(dash.totalActiveMembers, 2);
    expect(dash.totalMemberMealsToday, 1);
    expect(dash.totalGuestMealsToday, 1);
    expect(dash.absentMembers.length, 1);
    expect(dash.absentMembers.single.memberId, member2Id);

    final records = await attendanceRepo.listMemberAttendance();
    expect(AttendanceExportService.toCsv(records), contains('MEM0001'));
    expect(AttendanceExportService.toExcelXml(records), contains('Workbook'));
    final pdf = await AttendanceExportService.toPdf(records, title: 'Report');
    expect(pdf.isNotEmpty, isTrue);
  });
}
