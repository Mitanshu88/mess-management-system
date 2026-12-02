import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/services/settings_service.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AuthRepository auth;
  late SettingsService settingsService;

  const superAdminLogin = 'root.admin';
  const superAdminName = 'System Administrator';
  const strongPassword = 'StrongPass1!';
  const secondPassword = 'StrongPass2@';

  Future<void> createSuperAdmin() async {
    await auth.createInitialSuperAdmin(
      loginId: superAdminLogin,
      fullName: superAdminName,
      password: strongPassword,
    );
  }

  Future<String> getUserId(String loginId) async {
    final normalized = auth.normalizeLoginId(loginId);

    final user = await (db.select(db.staffUsers)
          ..where((u) => u.loginIdNormalized.equals(normalized)))
        .getSingle();

    return user.id;
  }

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    auth = AuthRepository(db);
    settingsService = SettingsService(db);

    await DatabaseSeeder.seedInitialData(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('First-run Super Admin setup', () {
    test('initially reports that Super Admin setup is required', () async {
      expect(await auth.hasSuperAdmin(), isFalse);
    });

    test('creates the initial Super Admin successfully and logs audit',
        () async {
      await createSuperAdmin();

      expect(await auth.hasSuperAdmin(), isTrue);

      final user = await (db.select(db.staffUsers)
            ..where((u) => u.loginIdNormalized.equals(superAdminLogin)))
          .getSingle();

      final role = await (db.select(db.userRoles)
            ..where((r) => r.id.equals(user.roleId)))
          .getSingle();

      expect(role.roleCode, 'SUPER_ADMIN');
      expect(user.accountStatus, 'ACTIVE');
      expect(user.mustChangePassword, isFalse);
      expect(user.passwordHash, isNot(strongPassword));

      final audits = await db.select(db.auditLogs).get();
      expect(audits.length, 1);
      expect(audits.first.eventType, 'SUPER_ADMIN_INITIALIZED');
    });

    test('prevents creation of a second initial Super Admin', () async {
      await createSuperAdmin();

      await expectLater(
        auth.createInitialSuperAdmin(
          loginId: 'second.admin',
          fullName: 'Second Administrator',
          password: strongPassword,
        ),
        throwsA(isA<StateError>()),
      );

      final users = await db.select(db.staffUsers).get();
      expect(users.length, 1);
    });
  });

  group('Authentication & Security', () {
    test('allows login with case-insensitive login ID', () async {
      await createSuperAdmin();

      final result = await auth.authenticate(
        loginId: '  ROOT.ADMIN ',
        password: strongPassword,
        deviceIdentifier: 'test-device-01',
        deviceName: 'Test Device',
      );

      expect(result.isSuccess, isTrue);
      expect(result.userId, isNotNull);
      expect(result.roleCode, 'SUPER_ADMIN');
      expect(result.sessionId, isNotNull);
      expect(result.sessionToken, isNotNull);
      expect(result.expiresAt, isNotNull);
    });

    test('prevents account enumeration across missing, inactive, and wrong password',
        () async {
      await createSuperAdmin();
      final superAdminId = await getUserId(superAdminLogin);

      final adminId = await auth.createAdmin(
        createdByUserId: superAdminId,
        loginId: 'mess.admin',
        fullName: 'Mess Admin',
        password: strongPassword,
      );

      await auth.setAdminAccountStatus(
        updatedByUserId: superAdminId,
        targetUserId: adminId,
        isActive: false,
        reason: 'Suspended',
      );

      final missingUser = await auth.authenticate(
        loginId: 'does.not.exist',
        password: strongPassword,
      );
      final inactiveUser = await auth.authenticate(
        loginId: 'mess.admin',
        password: strongPassword,
      );
      final wrongPassword = await auth.authenticate(
        loginId: superAdminLogin,
        password: 'WrongPassword1!',
      );

      expect(missingUser.isSuccess, isFalse);
      expect(inactiveUser.isSuccess, isFalse);
      expect(wrongPassword.isSuccess, isFalse);
      expect(missingUser.message, equals(inactiveUser.message));
      expect(inactiveUser.message, equals(wrongPassword.message));
    });

    test('locks account after five consecutive failed attempts', () async {
      await createSuperAdmin();

      for (var i = 0; i < 5; i++) {
        final result = await auth.authenticate(
          loginId: superAdminLogin,
          password: 'WrongPass1!',
        );

        expect(result.isSuccess, isFalse);
      }

      final userId = await getUserId(superAdminLogin);

      final settings = await (db.select(db.userSecuritySettings)
            ..where((s) => s.userId.equals(userId)))
          .getSingle();

      expect(settings.failedAttemptCount, 5);
      expect(settings.lockedUntil, isNotNull);
      expect(settings.lockedUntil!.isAfter(DateTime.now()), isTrue);

      final sixthAttempt = await auth.authenticate(
        loginId: superAdminLogin,
        password: strongPassword,
      );

      expect(sixthAttempt.isSuccess, isFalse);
      expect(sixthAttempt.message, contains('locked'));
    });

    test('Super Admin can update configurable security settings', () async {
      await createSuperAdmin();
      final superAdminId = await getUserId(superAdminLogin);

      await settingsService.updateSetting(
        settingKey: 'auth.lock_duration_minutes',
        newValue: '30',
        updatedByUserId: superAdminId,
        reason: 'Stricter lockout policy',
      );

      final policy = await settingsService.getAuthSecurityPolicy();
      expect(policy.lockDuration.inMinutes, 30);
    });
  });

  group('Admin account & password management', () {
    test('Super Admin can create, list, update, deactivate, and reset Admin',
        () async {
      await createSuperAdmin();
      final superAdminId = await getUserId(superAdminLogin);

      final adminId = await auth.createAdmin(
        createdByUserId: superAdminId,
        loginId: 'mess.admin',
        fullName: 'Mess Administrator',
        password: strongPassword,
      );

      final list = await auth.listAdminAccounts(requestedByUserId: superAdminId);
      expect(list.length, 1);
      expect(list.single.loginId, 'mess.admin');
      expect(list.single.mustChangePassword, isTrue);

      await auth.updateAdminAccount(
        updatedByUserId: superAdminId,
        targetUserId: adminId,
        fullName: 'Updated Mess Admin',
        mobileNumber: '9876543210',
      );

      final login = await auth.authenticate(
        loginId: 'mess.admin',
        password: strongPassword,
      );
      expect(login.isSuccess, isTrue);

      // Deactivating Admin must immediately revoke active session.
      await auth.setAdminAccountStatus(
        updatedByUserId: superAdminId,
        targetUserId: adminId,
        isActive: false,
        reason: 'Transferred',
      );

      final validatedAfterDeactivation = await auth.validateSession(
        userId: adminId,
        sessionId: login.sessionId!,
        sessionToken: login.sessionToken!,
      );
      expect(validatedAfterDeactivation, isNull);

      // Reactivate and reset password.
      await auth.setAdminAccountStatus(
        updatedByUserId: superAdminId,
        targetUserId: adminId,
        isActive: true,
        reason: 'Returned',
      );

      await auth.resetAdminPassword(
        resetByUserId: superAdminId,
        targetUserId: adminId,
        newPassword: secondPassword,
      );

      final loginAfterReset = await auth.authenticate(
        loginId: 'mess.admin',
        password: secondPassword,
      );
      expect(loginAfterReset.isSuccess, isTrue);
      expect(loginAfterReset.mustChangePassword, isTrue);
    });

    test('Admin cannot create another Admin account', () async {
      await createSuperAdmin();
      final superAdminId = await getUserId(superAdminLogin);

      final adminId = await auth.createAdmin(
        createdByUserId: superAdminId,
        loginId: 'mess.admin',
        fullName: 'Mess Administrator',
        password: strongPassword,
      );

      await expectLater(
        auth.createAdmin(
          createdByUserId: adminId,
          loginId: 'another.admin',
          fullName: 'Another Administrator',
          password: strongPassword,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('changePassword clears mustChangePassword and enforces history',
        () async {
      await createSuperAdmin();
      final superAdminId = await getUserId(superAdminLogin);

      final adminId = await auth.createAdmin(
        createdByUserId: superAdminId,
        loginId: 'mess.admin',
        fullName: 'Mess Administrator',
        password: strongPassword,
      );

      // Cannot reuse current password.
      await expectLater(
        auth.changePassword(
          userId: adminId,
          currentPassword: strongPassword,
          newPassword: strongPassword,
        ),
        throwsA(isA<ArgumentError>()),
      );

      await auth.changePassword(
        userId: adminId,
        currentPassword: strongPassword,
        newPassword: secondPassword,
      );

      final admin = await (db.select(db.staffUsers)
            ..where((u) => u.id.equals(adminId)))
          .getSingle();
      expect(admin.mustChangePassword, isFalse);
    });
  });

  group('Session management', () {
    test('new login replaces the previous active session', () async {
      await createSuperAdmin();

      final firstLogin = await auth.authenticate(
        loginId: superAdminLogin,
        password: strongPassword,
      );
      expect(firstLogin.isSuccess, isTrue);

      final secondLogin = await auth.authenticate(
        loginId: superAdminLogin,
        password: strongPassword,
      );
      expect(secondLogin.isSuccess, isTrue);

      final sessions = await db.select(db.userSessions).get();
      expect(sessions.length, 2);

      final activeSessions =
          sessions.where((session) => session.isActive).toList();
      expect(activeSessions.length, 1);
      expect(activeSessions.single.id, secondLogin.sessionId);
    });

    test('validateSession revokes timed-out inactive session', () async {
      await createSuperAdmin();

      final login = await auth.authenticate(
        loginId: superAdminLogin,
        password: strongPassword,
      );

      // Backdate lastActivityAt by 45 minutes.
      await (db.update(db.userSessions)
            ..where((s) => s.id.equals(login.sessionId!)))
          .write(
        UserSessionsCompanion(
          lastActivityAt: Value(
            DateTime.now().toUtc().subtract(const Duration(minutes: 45)),
          ),
        ),
      );

      final validated = await auth.validateSession(
        userId: login.userId!,
        sessionId: login.sessionId!,
        sessionToken: login.sessionToken!,
        inactivityTimeout: const Duration(minutes: 30),
      );

      expect(validated, isNull);

      final session = await (db.select(db.userSessions)
            ..where((s) => s.id.equals(login.sessionId!))
            ..orderBy([(s) => OrderingTerm.desc(s.createdAt)]))
          .getSingle();
      expect(session.isActive, isFalse);
      expect(session.revokedReason, 'INACTIVITY_TIMEOUT');
    });

    test('revokes an active session using its token', () async {
      await createSuperAdmin();

      final login = await auth.authenticate(
        loginId: superAdminLogin,
        password: strongPassword,
      );

      final revoked = await auth.revokeSession(
        userId: login.userId!,
        sessionToken: login.sessionToken!,
      );

      expect(revoked, isTrue);

      final session = await (db.select(db.userSessions)
            ..where((s) => s.id.equals(login.sessionId!)))
          .getSingle();

      expect(session.isActive, isFalse);
      expect(session.revokedReason, 'USER_LOGOUT');
    });
  });
}
