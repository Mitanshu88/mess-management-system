import '../data/auth_repository.dart';

enum AuthStatus {
  needsInitialSetup,
  unauthenticated,
  mustChangePassword,
  authenticated,
}

class AuthState {
  const AuthState({
    required this.status,
    this.session,
  });

  const AuthState.needsInitialSetup()
      : status = AuthStatus.needsInitialSetup,
        session = null;

  const AuthState.unauthenticated()
      : status = AuthStatus.unauthenticated,
        session = null;

  const AuthState.mustChangePassword(ValidatedSession this.session)
      : status = AuthStatus.mustChangePassword;

  const AuthState.authenticated(ValidatedSession this.session)
      : status = AuthStatus.authenticated;

  final AuthStatus status;
  final ValidatedSession? session;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isSuperAdmin => session?.roleCode == 'SUPER_ADMIN';
}
