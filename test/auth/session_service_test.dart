import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/auth/data/secure_session_storage.dart';
import 'package:armess_app/features/auth/data/session_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureSessionStorage extends SecureSessionStorage {
  StoredSession? _stored;
  bool shouldFailOnSave = false;

  @override
  Future<void> saveSession({
    required String token,
    required String userId,
    required String sessionId,
  }) async {
    if (shouldFailOnSave) {
      throw StateError('Simulated secure storage failure');
    }
    _stored = StoredSession(
      token: token,
      userId: userId,
      sessionId: sessionId,
    );
  }

  @override
  Future<StoredSession?> readSession() async => _stored;

  @override
  Future<void> clearSession() async {
    _stored = null;
  }
}

void main() {
  late AppDatabase db;
  late AuthRepository auth;
  late _InMemorySecureSessionStorage storage;
  late SessionService sessionService;

  const superAdminLogin = 'root.admin';
  const strongPassword = 'StrongPass1!';

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    auth = AuthRepository(db);
    storage = _InMemorySecureSessionStorage();
    sessionService = SessionService(
      authRepository: auth,
      secureStorage: storage,
    );

    await DatabaseSeeder.seedInitialData(db);
    await auth.createInitialSuperAdmin(
      loginId: superAdminLogin,
      fullName: 'Root Admin',
      password: strongPassword,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('login stores credentials and restoreSession validates them', () async {
    final result = await sessionService.login(
      loginId: superAdminLogin,
      password: strongPassword,
    );

    expect(result.isSuccess, isTrue);
    expect(await storage.readSession(), isNotNull);

    final restored = await sessionService.restoreSession();
    expect(restored, isNotNull);
    expect(restored!.userId, result.userId);
    expect(restored.roleCode, 'SUPER_ADMIN');
  });

  test('logout revokes DB session and clears secure storage', () async {
    await sessionService.login(
      loginId: superAdminLogin,
      password: strongPassword,
    );

    await sessionService.logout();

    expect(await storage.readSession(), isNull);
    expect(await sessionService.restoreSession(), isNull);

    final sessions = await db.select(db.userSessions).get();
    expect(sessions.single.isActive, isFalse);
    expect(sessions.single.revokedReason, 'USER_LOGOUT');
  });

  test('secure storage failure on login revokes DB session', () async {
    storage.shouldFailOnSave = true;

    await expectLater(
      sessionService.login(
        loginId: superAdminLogin,
        password: strongPassword,
      ),
      throwsA(isA<StateError>()),
    );

    final sessions = await db.select(db.userSessions).get();
    expect(sessions.single.isActive, isFalse);
    expect(sessions.single.revokedReason, 'SECURE_STORAGE_FAILURE');
  });
}
