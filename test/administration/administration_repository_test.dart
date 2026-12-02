import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/administration/data/administration_repository.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late AdministrationRepository adminRepo;
  late String superAdminId;
  late String regularAdminId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    await DatabaseSeeder.seedInitialData(db);
    authRepo = AuthRepository(db);
    adminRepo = AdministrationRepository(db, authRepository: authRepo);

    await authRepo.createInitialSuperAdmin(
      loginId: 'superadmin',
      fullName: 'Super Admin',
      password: 'Password@123',
    );
    final users = await db.select(db.staffUsers).get();
    superAdminId = users.first.id;

    regularAdminId = await adminRepo.createAdmin(
      actorUserId: superAdminId,
      loginId: 'admin.ops',
      fullName: 'Ops Admin',
      temporaryPassword: 'TempPass@123',
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Super Admin can update settings with version history; Admin cannot',
      () async {
    final settings = await adminRepo.listSettings();
    expect(settings, isNotEmpty);
    final target = settings.first;

    await expectLater(
      () => adminRepo.updateSetting(
        settingKey: target.settingKey,
        newValue: '10',
        updatedByUserId: regularAdminId,
        reason: 'Unauthorized attempt',
      ),
      throwsStateError,
    );

    await adminRepo.updateSetting(
      settingKey: target.settingKey,
      newValue: '10',
      updatedByUserId: superAdminId,
      reason: 'Policy update',
    );

    final versions = await adminRepo.getSettingVersions(target.id);
    expect(versions.length, 1);
    expect(versions.first.newValue, '10');
    expect(versions.first.reason, 'Policy update');
  });

  test('Maker-checker enforces separation of duties and immutability',
      () async {
    final reqId = await adminRepo.createApprovalRequest(
      actionType: 'BAR_REVERSAL',
      sourceType: 'BAR_SALE',
      sourceId: 'sale-001',
      requestedByUserId: regularAdminId,
      requestReason: 'Wrong item billed',
    );

    // Self-approval must fail
    await expectLater(
      () => adminRepo.decideApprovalRequest(
        requestId: reqId,
        decision: 'APPROVED',
        decidedByUserId: regularAdminId,
        reason: 'Trying self-approve',
      ),
      throwsStateError,
    );

    // Super Admin approves
    await adminRepo.decideApprovalRequest(
      requestId: reqId,
      decision: 'APPROVED',
      decidedByUserId: superAdminId,
      reason: 'Verified with receipt',
    );

    // Immutable once decided
    await expectLater(
      () => adminRepo.decideApprovalRequest(
        requestId: reqId,
        decision: 'REJECTED',
        decidedByUserId: superAdminId,
        reason: 'Changing mind',
      ),
      throwsStateError,
    );

    final approved = await adminRepo.listApprovalRequests(status: 'APPROVED');
    expect(approved.length, 1);
    expect(approved.first.id, reqId);
  });

  test('Notifications, read receipts, application logs, and audit logs work',
      () async {
    final notifId = await adminRepo.createNotification(
      title: 'System Notice',
      message: 'Monthly billing ready',
      targetRoleCode: 'SUPER_ADMIN',
    );

    final unread = await adminRepo.listNotificationsForUser(
      superAdminId,
      roleCode: 'SUPER_ADMIN',
    );
    expect(unread.any((n) => n.id == notifId && !n.isRead), isTrue);

    await adminRepo.markNotificationRead(
      notificationId: notifId,
      userId: superAdminId,
    );

    final read = await adminRepo.listNotificationsForUser(
      superAdminId,
      roleCode: 'SUPER_ADMIN',
    );
    expect(read.firstWhere((n) => n.id == notifId).isRead, isTrue);

    await adminRepo.logApplicationEvent(
      level: 'WARN',
      module: 'REPORTS',
      message: 'Cache miss handled gracefully',
    );
    final appLogs = await adminRepo.listApplicationLogs(level: 'WARN');
    expect(appLogs.length, 1);

    final auditLogs = await adminRepo.listAuditLogs();
    expect(auditLogs, isNotEmpty);
  });
}
