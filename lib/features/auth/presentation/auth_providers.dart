import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/auth_repository.dart';
import '../data/secure_session_storage.dart';
import '../data/session_service.dart';
import '../domain/auth_state.dart';

final secureSessionStorageProvider = Provider<SecureSessionStorage>((ref) {
  return SecureSessionStorage();
});

final authRepositoryProvider = FutureProvider<AuthRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return AuthRepository(db);
});

final sessionServiceProvider = FutureProvider<SessionService>((ref) async {
  final authRepository = await ref.watch(authRepositoryProvider.future);
  final secureStorage = ref.watch(secureSessionStorageProvider);
  return SessionService(
    authRepository: authRepository,
    secureStorage: secureStorage,
  );
});

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final authRepo = await ref.watch(authRepositoryProvider.future);
    final hasSuperAdmin = await authRepo.hasSuperAdmin();
    if (!hasSuperAdmin) {
      return const AuthState.needsInitialSetup();
    }

    final sessionService = await ref.watch(sessionServiceProvider.future);
    final session = await sessionService.restoreSession();
    return _stateFromSession(session);
  }

  AuthState _stateFromSession(ValidatedSession? session) {
    if (session == null) {
      return const AuthState.unauthenticated();
    }
    if (session.mustChangePassword) {
      return AuthState.mustChangePassword(session);
    }
    return AuthState.authenticated(session);
  }

  Future<void> completeInitialSetup({
    required String loginId,
    required String fullName,
    required String password,
    String? mobileNumber,
    String? email,
  }) async {
    final authRepo = await ref.read(authRepositoryProvider.future);
    await authRepo.createInitialSuperAdmin(
      loginId: loginId,
      fullName: fullName,
      password: password,
      mobileNumber: mobileNumber,
      email: email,
    );
    state = const AsyncData(AuthState.unauthenticated());
  }

  Future<AuthResult> login({
    required String loginId,
    required String password,
    String? deviceIdentifier,
    String? deviceName,
  }) async {
    final sessionService = await ref.read(sessionServiceProvider.future);
    final result = await sessionService.login(
      loginId: loginId,
      password: password,
      deviceIdentifier: deviceIdentifier,
      deviceName: deviceName,
    );

    if (result.isSuccess) {
      final session = await sessionService.refreshSession();
      state = AsyncData(_stateFromSession(session));
    }

    return result;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final currentSession = state.value?.session;
    if (currentSession == null) {
      throw StateError('No active session.');
    }

    final authRepo = await ref.read(authRepositoryProvider.future);
    await authRepo.changePassword(
      userId: currentSession.userId,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );

    final sessionService = await ref.read(sessionServiceProvider.future);
    final refreshed = await sessionService.refreshSession();
    state = AsyncData(_stateFromSession(refreshed));
  }

  Future<void> refreshSession() async {
    final sessionService = await ref.read(sessionServiceProvider.future);
    final refreshed = await sessionService.refreshSession();
    state = AsyncData(_stateFromSession(refreshed));
  }

  Future<void> logout() async {
    final sessionService = await ref.read(sessionServiceProvider.future);
    await sessionService.logout();
    state = const AsyncData(AuthState.unauthenticated());
  }
}
