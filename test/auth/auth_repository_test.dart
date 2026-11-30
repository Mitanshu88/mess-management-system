import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';

void main() {
  late AppDatabase db;
  late AuthRepository auth;

  const superAdminLogin = 'root.admin';
  const superAdminName = 'System Administrator';
  const strongPassword = 'StrongPass1!';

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

    await DatabaseSeeder.seedInitialData(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('First-run Super Admin setup', () {
    test('initially reports that Super Admin setup is required', () async {
      expect(await auth.hasSuperAdmin(), isFalse);
    });

    test('creates the initial Super Admin successfully', () async {
      await createSuperAdmin();

      expect(await auth.hasSuperAdmin(), isTrue);

      final user = await (db.select(db.staffUsers)
            ..where((u) =>
                u.loginIdNormalized.equals(superAdminLogin)))
          .getSingle();

      final role = await (db.select(db.userRoles)
            ..where((r) => r.id.equals(user.roleId)))
          .getSingle();

      expect(role.roleCode, 'SUPER_ADMIN');
      expect(user.accountStatus, 'ACTIVE');
      expect(user.mustChangePassword, isFalse);
      expect(user.passwordHash, isNot(strongPassword));

      final settings = await (db.select(db.userSecuritySettings)
            ..where((s) => s.userId.equals(user.id)))
          .getSingle();

      expect(settings.failedAttemptCount, 0);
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

  group('Authentication', () {
    test('allows login with correct credentials', () async {
      await createSuperAdmin();

      final result = await auth.authenticate(
        loginId: superAdminLogin,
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

    test('rejects an incorrect password', () async {
      await createSuperAdmin();

      final result = await auth.authenticate(
        loginId: superAdminLogin,
        password: 'WrongPass1!',
      );

      expect(result.isSuccess, isFalse);
      expect(result.message, isNotNull);

      final attempts = await db.select(db.loginAttempts).get();
      expect(attempts.length, 1);
      expect(attempts.first.attemptStatus, 'FAILED');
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
      expect(
        sixthAttempt.message,
        contains('locked'),
      );
    });
  });

  group('Admin account management', () {
    test('Super Admin can create an Admin account', () async {
      await createSuperAdmin();

      final superAdminId = await getUserId(superAdminLogin);

      await auth.createAdmin(
        createdByUserId: superAdminId,
        loginId: 'mess.admin',
        fullName: 'Mess Administrator',
        password: strongPassword,
      );

      final admin = await (db.select(db.staffUsers)
            ..where((u) => u.loginIdNormalized.equals('mess.admin')))
          .getSingle();

      final role = await (db.select(db.userRoles)
            ..where((r) => r.id.equals(admin.roleId)))
          .getSingle();

      expect(role.roleCode, 'ADMIN');
      expect(admin.createdBy, superAdminId);
      expect(admin.mustChangePassword, isTrue);
    });

    test('Admin cannot create another Admin account', () async {
      await createSuperAdmin();

      final superAdminId = await getUserId(superAdminLogin);

      await auth.createAdmin(
        createdByUserId: superAdminId,
        loginId: 'mess.admin',
        fullName: 'Mess Administrator',
        password: strongPassword,
      );

      final adminId = await getUserId('mess.admin');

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

      final oldSession = sessions.firstWhere(
        (session) => session.id == firstLogin.sessionId,
      );

      expect(oldSession.isActive, isFalse);
      expect(oldSession.revokedReason, 'REPLACED_BY_NEW_LOGIN');
    });

    test('revokes an active session using its token', () async {
      await createSuperAdmin();

      final login = await auth.authenticate(
        loginId: superAdminLogin,
        password: strongPassword,
      );

      expect(login.isSuccess, isTrue);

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
