import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/auth/data/secure_session_storage.dart';

class SessionService {
  SessionService({
    required this._authRepository,
    required this._secureStorage,
    this.inactivityTimeout = const Duration(minutes: 30),
  });

  final AuthRepository _authRepository;
  final SecureSessionStorage _secureStorage;

  final Duration inactivityTimeout;

  Future<AuthResult> login({
    required String loginId,
    required String password,
    String? deviceIdentifier,
    String? deviceName,
  }) async {
    final result = await _authRepository.authenticate(
      loginId: loginId,
      password: password,
      deviceIdentifier: deviceIdentifier,
      deviceName: deviceName,
    );

    if (!result.isSuccess) return result;

    try {
      await _secureStorage.saveSession(
        token: result.sessionToken!,
        userId: result.userId!,
        sessionId: result.sessionId!,
      );

      return result;
    } catch (_) {
      // Prevent an active database session from remaining inaccessible
      // if operating-system secure storage fails.
      await _authRepository.revokeSession(
        userId: result.userId!,
        sessionToken: result.sessionToken!,
        reason: 'SECURE_STORAGE_FAILURE',
      );

      rethrow;
    }
  }

  Future<ValidatedSession?> restoreSession() async {
    final stored = await _secureStorage.readSession();

    if (stored == null) {
      await _secureStorage.clearSession();
      return null;
    }

    try {
      final session = await _authRepository.validateSession(
        userId: stored.userId,
        sessionId: stored.sessionId,
        sessionToken: stored.token,
        inactivityTimeout: inactivityTimeout,
      );

      if (session == null) {
        await _secureStorage.clearSession();
      }

      return session;
    } catch (_) {
      // Invalid or unreadable credentials must never be treated
      // as an authenticated session.
      await _secureStorage.clearSession();
      rethrow;
    }
  }

  Future<ValidatedSession?> refreshSession() async {
    return restoreSession();
  }

  Future<void> logout() async {
    final stored = await _secureStorage.readSession();

    try {
      if (stored != null) {
        await _authRepository.revokeSession(
          userId: stored.userId,
          sessionToken: stored.token,
          reason: 'USER_LOGOUT',
        );
      }
    } finally {
      // Always remove local credentials, even if database revocation fails.
      await _secureStorage.clearSession();
    }
  }
}

