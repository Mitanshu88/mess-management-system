import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/password_service.dart';

class AuthRepository {
  AuthRepository(this._db);

  final AppDatabase _db;

  static const _uuid = Uuid();
  static const int _maxFailedAttempts = 5;
  static const Duration _lockDuration = Duration(minutes: 15);
  static const Duration _sessionDuration = Duration(hours: 8);

  String normalizeLoginId(String loginId) {
    return loginId.trim().toLowerCase();
  }

  bool _isValidLoginId(String loginId) {
    return RegExp(r'^[a-zA-Z0-9._-]{4,50}$').hasMatch(loginId);
  }

  String _generateEmployeeCode(String prefix) {
    return '$prefix-${_uuid.v4().substring(0, 8).toUpperCase()}';
  }

  String _generateSessionToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String _hashSessionToken(String token) {
    return sha256.convert(utf8.encode(token)).toString();
  }

  Future<UserRole> _getRole(String roleCode) async {
    final role = await (_db.select(_db.userRoles)
          ..where((r) =>
              r.roleCode.equals(roleCode) & r.isActive.equals(true)))
        .getSingleOrNull();

    if (role == null) {
      throw StateError(
        'Required role $roleCode is missing. Run DatabaseSeeder first.',
      );
    }

    return role;
  }

  Future<bool> hasSuperAdmin() async {
    final role = await (_db.select(_db.userRoles)
          ..where((r) => r.roleCode.equals('SUPER_ADMIN')))
        .getSingleOrNull();

    if (role == null) return false;

    final accounts = await (_db.select(_db.staffUsers)
          ..where((u) => u.roleId.equals(role.id)))
        .get();

    // Any existing Super Admin record permanently closes first-run setup.
    // A deactivated account must not permit another initial Super Admin.
    return accounts.isNotEmpty;
  }

  Future<void> createInitialSuperAdmin({
    required String loginId,
    required String fullName,
    required String password,
    String? mobileNumber,
    String? email,
  }) async {
    final normalizedLoginId = normalizeLoginId(loginId);

    if (!_isValidLoginId(normalizedLoginId)) {
      throw ArgumentError(
        'Login ID must be 4–50 characters and contain only letters, '
        'numbers, dots, underscores or hyphens.',
      );
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    if (!PasswordService.isPasswordPolicyValid(password)) {
      throw ArgumentError(
        'Password must contain at least 8 characters, including uppercase, '
        'lowercase, a number and a special character.',
      );
    }

    // Expensive password hashing is performed before opening the transaction.
    final passwordHash = await PasswordService.hashPassword(password);
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final role = await _getRole('SUPER_ADMIN');

      final existingAccounts = await (_db.select(_db.staffUsers)
            ..where((u) => u.roleId.equals(role.id)))
          .get();

      if (existingAccounts.isNotEmpty) {
        throw StateError('Initial Super Admin setup has already been completed.');
      }

      final duplicate = await (_db.select(_db.staffUsers)
            ..where((u) =>
                u.loginIdNormalized.equals(normalizedLoginId)))
          .getSingleOrNull();

      if (duplicate != null) {
        throw StateError('This login ID is already in use.');
      }

      final userId = _uuid.v4();

      await _db.into(_db.staffUsers).insert(
            StaffUsersCompanion.insert(
              id: userId,
              employeeCode: _generateEmployeeCode('SYS'),
              loginId: Value(loginId.trim()),
              loginIdNormalized: Value(normalizedLoginId),
              passwordHash: passwordHash,
              fullName: fullName.trim(),
              roleId: role.id,
              mobileNumber: Value(mobileNumber?.trim()),
              email: Value(email?.trim()),
              accountStatus: const Value('ACTIVE'),
              mustChangePassword: const Value(false),
              createdBy: const Value(null),
              passwordChangedAt: Value(now),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      await _db.into(_db.userSecuritySettings).insert(
            UserSecuritySettingsCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              failedAttemptCount: const Value(0),
              passwordChangedAt: Value(now),
              updatedAt: now,
            ),
          );
    });
  }

  Future<void> createAdmin({
    required String createdByUserId,
    required String loginId,
    required String fullName,
    required String password,
    String? mobileNumber,
    String? email,
  }) async {
    final normalizedLoginId = normalizeLoginId(loginId);

    if (!_isValidLoginId(normalizedLoginId)) {
      throw ArgumentError('Invalid login ID format.');
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    if (!PasswordService.isPasswordPolicyValid(password)) {
      throw ArgumentError('Password does not meet the password policy.');
    }

    final passwordHash = await PasswordService.hashPassword(password);
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final actor = await (_db.select(_db.staffUsers)
            ..where((u) => u.id.equals(createdByUserId)))
          .getSingleOrNull();

      if (actor == null || actor.accountStatus != 'ACTIVE') {
        throw StateError('An active Super Admin account is required.');
      }

      final superAdminRole = await _getRole('SUPER_ADMIN');

      if (actor.roleId != superAdminRole.id) {
        throw StateError('Only a Super Admin can create Admin accounts.');
      }

      final adminRole = await _getRole('ADMIN');

      final duplicate = await (_db.select(_db.staffUsers)
            ..where((u) =>
                u.loginIdNormalized.equals(normalizedLoginId)))
          .getSingleOrNull();

      if (duplicate != null) {
        throw StateError('This login ID is already in use.');
      }

      final userId = _uuid.v4();

      await _db.into(_db.staffUsers).insert(
            StaffUsersCompanion.insert(
              id: userId,
              employeeCode: _generateEmployeeCode('ADM'),
              loginId: Value(loginId.trim()),
              loginIdNormalized: Value(normalizedLoginId),
              passwordHash: passwordHash,
              fullName: fullName.trim(),
              roleId: adminRole.id,
              mobileNumber: Value(mobileNumber?.trim()),
              email: Value(email?.trim()),
              accountStatus: const Value('ACTIVE'),
              mustChangePassword: const Value(true),
              createdBy: Value(createdByUserId),
              passwordChangedAt: Value(now),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      await _db.into(_db.userSecuritySettings).insert(
            UserSecuritySettingsCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              failedAttemptCount: const Value(0),
              passwordChangedAt: Value(now),
              updatedAt: now,
            ),
          );
    });
  }

  Future<AuthResult> authenticate({
    required String loginId,
    required String password,
    String? deviceIdentifier,
    String? deviceName,
  }) async {
    final normalizedLoginId = normalizeLoginId(loginId);
    final now = DateTime.now().toUtc();

    final user = await (_db.select(_db.staffUsers)
          ..where((u) =>
              u.loginIdNormalized.equals(normalizedLoginId)))
        .getSingleOrNull();

    if (user == null) {
      await _recordLoginAttempt(
        loginId: loginId,
        normalizedLoginId: normalizedLoginId,
        status: 'FAILED',
        reason: 'INVALID_CREDENTIALS',
        deviceIdentifier: deviceIdentifier,
        attemptedAt: now,
      );

      return AuthResult.failure('Invalid login ID or password.');
    }

    if (user.accountStatus != 'ACTIVE') {
      await _recordLoginAttempt(
        loginId: loginId,
        normalizedLoginId: normalizedLoginId,
        userId: user.id,
        status: 'FAILED',
        reason: 'ACCOUNT_INACTIVE',
        deviceIdentifier: deviceIdentifier,
        attemptedAt: now,
      );

      return AuthResult.failure('This account is inactive.');
    }

    final security = await (_db.select(_db.userSecuritySettings)
          ..where((s) => s.userId.equals(user.id)))
        .getSingleOrNull();

    if (security?.lockedUntil != null &&
        security!.lockedUntil!.isAfter(now)) {
      await _recordLoginAttempt(
        loginId: loginId,
        normalizedLoginId: normalizedLoginId,
        userId: user.id,
        status: 'LOCKED',
        reason: 'ACCOUNT_LOCKED',
        deviceIdentifier: deviceIdentifier,
        attemptedAt: now,
      );

      return AuthResult.failure(
        'Account temporarily locked. Try again after '
        '${security.lockedUntil!.toLocal()}.',
      );
    }

    final passwordValid = await PasswordService.verifyPassword(
      password: password,
      storedHash: user.passwordHash,
    );

    if (!passwordValid) {
      final failedCount = (security?.failedAttemptCount ?? 0) + 1;
      final lockedUntil =
          failedCount >= _maxFailedAttempts ? now.add(_lockDuration) : null;

      await _db.transaction(() async {
        await _saveSecuritySettings(
          userId: user.id,
          failedAttemptCount: failedCount,
          lockedUntil: lockedUntil,
          lastLoginAt: security?.lastLoginAt,
          passwordChangedAt: security?.passwordChangedAt,
          passwordResetAt: security?.passwordResetAt,
          now: now,
        );

        await _recordLoginAttempt(
          loginId: loginId,
          normalizedLoginId: normalizedLoginId,
          userId: user.id,
          status: lockedUntil == null ? 'FAILED' : 'LOCKED',
          reason: 'INVALID_CREDENTIALS',
          deviceIdentifier: deviceIdentifier,
          attemptedAt: now,
        );
      });

      if (lockedUntil != null) {
        return AuthResult.failure(
          'Too many failed attempts. Account locked for 15 minutes.',
        );
      }

      return AuthResult.failure('Invalid login ID or password.');
    }

    final token = _generateSessionToken();
    final tokenHash = _hashSessionToken(token);
    final sessionId = _uuid.v4();
    final expiresAt = now.add(_sessionDuration);

    await _db.transaction(() async {
      // Revoke any previous active session for this account.
      await (_db.update(_db.userSessions)
            ..where((s) =>
                s.userId.equals(user.id) & s.isActive.equals(true)))
          .write(
        UserSessionsCompanion(
          isActive: const Value(false),
          revokedAt: Value(now),
          revokedReason: const Value('REPLACED_BY_NEW_LOGIN'),
        ),
      );

      await _db.into(_db.userSessions).insert(
            UserSessionsCompanion.insert(
              id: sessionId,
              userId: user.id,
              sessionTokenHash: tokenHash,
              deviceIdentifier: Value(deviceIdentifier),
              deviceName: Value(deviceName),
              createdAt: now,
              lastActivityAt: now,
              expiresAt: expiresAt,
            ),
          );

      await _saveSecuritySettings(
        userId: user.id,
        failedAttemptCount: 0,
        lockedUntil: null,
        lastLoginAt: now,
        passwordChangedAt: security?.passwordChangedAt,
        passwordResetAt: security?.passwordResetAt,
        now: now,
      );

      await (_db.update(_db.staffUsers)
            ..where((u) => u.id.equals(user.id)))
          .write(
        StaffUsersCompanion(
          lastLoginAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await _recordLoginAttempt(
        loginId: loginId,
        normalizedLoginId: normalizedLoginId,
        userId: user.id,
        status: 'SUCCESS',
        reason: null,
        deviceIdentifier: deviceIdentifier,
        attemptedAt: now,
      );
    });

    return AuthResult.success(
      userId: user.id,
      fullName: user.fullName,
      roleCode: await _getRoleCode(user.roleId),
      sessionId: sessionId,
      sessionToken: token,
      expiresAt: expiresAt,
      mustChangePassword: user.mustChangePassword,
    );
  }

  Future<String> _getRoleCode(String roleId) async {
    final role = await (_db.select(_db.userRoles)
          ..where((r) => r.id.equals(roleId)))
        .getSingleOrNull();

    if (role == null) {
      throw StateError('User role could not be found.');
    }

    return role.roleCode;
  }

  Future<void> _saveSecuritySettings({
    required String userId,
    required int failedAttemptCount,
    required DateTime? lockedUntil,
    required DateTime? lastLoginAt,
    required DateTime? passwordChangedAt,
    required DateTime? passwordResetAt,
    required DateTime now,
  }) async {
    final existing = await (_db.select(_db.userSecuritySettings)
          ..where((s) => s.userId.equals(userId)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.userSecuritySettings).insert(
            UserSecuritySettingsCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              failedAttemptCount: Value(failedAttemptCount),
              lockedUntil: Value(lockedUntil),
              lastLoginAt: Value(lastLoginAt),
              passwordChangedAt: Value(passwordChangedAt),
              passwordResetAt: Value(passwordResetAt),
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.userSecuritySettings)
            ..where((s) => s.userId.equals(userId)))
          .write(
        UserSecuritySettingsCompanion(
          failedAttemptCount: Value(failedAttemptCount),
          lockedUntil: Value(lockedUntil),
          lastLoginAt: Value(lastLoginAt),
          passwordChangedAt: Value(passwordChangedAt),
          passwordResetAt: Value(passwordResetAt),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<void> _recordLoginAttempt({
    required String loginId,
    required String normalizedLoginId,
    String? userId,
    required String status,
    String? reason,
    String? deviceIdentifier,
    required DateTime attemptedAt,
  }) async {
    await _db.into(_db.loginAttempts).insert(
          LoginAttemptsCompanion.insert(
            id: _uuid.v4(),
            enteredLoginId: loginId,
            normalizedLoginId: normalizedLoginId,
            userId: Value(userId),
            attemptStatus: status,
            failureReason: Value(reason),
            deviceIdentifier: Value(deviceIdentifier),
            attemptedAt: attemptedAt,
          ),
        );
  }

  Future<ValidatedSession?> validateSession({
    required String userId,
    required String sessionId,
    required String sessionToken,
    Duration inactivityTimeout = const Duration(minutes: 30),
  }) async {
    if (userId.isEmpty || sessionId.isEmpty || sessionToken.isEmpty) {
      return null;
    }

    if (inactivityTimeout <= Duration.zero) {
      throw ArgumentError.value(
        inactivityTimeout,
        'inactivityTimeout',
        'Must be greater than zero.',
      );
    }

    final now = DateTime.now().toUtc();
    final tokenHash = _hashSessionToken(sessionToken);

    final session = await (_db.select(_db.userSessions)
          ..where((s) =>
              s.id.equals(sessionId) &
              s.userId.equals(userId) &
              s.sessionTokenHash.equals(tokenHash) &
              s.isActive.equals(true)))
        .getSingleOrNull();

    if (session == null) return null;

    final user = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();

    if (user == null || user.accountStatus != 'ACTIVE') {
      await revokeSession(
        userId: userId,
        sessionToken: sessionToken,
        reason: 'ACCOUNT_INACTIVE_OR_MISSING',
      );
      return null;
    }

    final expired = !session.expiresAt.isAfter(now);
    final inactive =
        now.difference(session.lastActivityAt) >= inactivityTimeout;

    if (expired || inactive) {
      await (_db.update(_db.userSessions)
            ..where((s) =>
                s.id.equals(sessionId) &
                s.userId.equals(userId) &
                s.isActive.equals(true)))
          .write(
        UserSessionsCompanion(
          isActive: const Value(false),
          revokedAt: Value(now),
          revokedReason: Value(
            expired ? 'SESSION_EXPIRED' : 'INACTIVITY_TIMEOUT',
          ),
        ),
      );

      return null;
    }

    // Refresh only the last activity timestamp.
    // The original eight-hour expiry is not extended.
    await (_db.update(_db.userSessions)
          ..where((s) =>
              s.id.equals(sessionId) &
              s.userId.equals(userId) &
              s.sessionTokenHash.equals(tokenHash) &
              s.isActive.equals(true)))
        .write(
      UserSessionsCompanion(
        lastActivityAt: Value(now),
      ),
    );

    return ValidatedSession(
      userId: user.id,
      fullName: user.fullName,
      sessionId: session.id,
      roleCode: await _getRoleCode(user.roleId),
      mustChangePassword: user.mustChangePassword,
      expiresAt: session.expiresAt,
    );
  }
  Future<bool> revokeSession({
    required String userId,
    required String sessionToken,
    String reason = 'USER_LOGOUT',
  }) async {
    final tokenHash = _hashSessionToken(sessionToken);
    final now = DateTime.now().toUtc();

    final updated = await (_db.update(_db.userSessions)
          ..where((s) =>
              s.userId.equals(userId) &
              s.sessionTokenHash.equals(tokenHash) &
              s.isActive.equals(true)))
        .write(
      UserSessionsCompanion(
        isActive: const Value(false),
        revokedAt: Value(now),
        revokedReason: Value(reason),
      ),
    );

    return updated > 0;
  }
}

class AuthResult {
  const AuthResult._({
    required this.isSuccess,
    this.message,
    this.userId,
    this.fullName,
    this.roleCode,
    this.sessionId,
    this.sessionToken,
    this.expiresAt,
    this.mustChangePassword = false,
  });

  final bool isSuccess;
  final String? message;
  final String? userId;
  final String? fullName;
  final String? roleCode;
  final String? sessionId;
  final String? sessionToken;
  final DateTime? expiresAt;
  final bool mustChangePassword;

  factory AuthResult.failure(String message) {
    return AuthResult._(
      isSuccess: false,
      message: message,
    );
  }

  factory AuthResult.success({
    required String userId,
    required String fullName,
    required String roleCode,
    required String sessionId,
    required String sessionToken,
    required DateTime expiresAt,
    required bool mustChangePassword,
  }) {
    return AuthResult._(
      isSuccess: true,
      userId: userId,
      fullName: fullName,
      roleCode: roleCode,
      sessionId: sessionId,
      sessionToken: sessionToken,
      expiresAt: expiresAt,
      mustChangePassword: mustChangePassword,
    );
  }
}

class ValidatedSession {
  const ValidatedSession({
    required this.userId,
    required this.fullName,
    required this.sessionId,
    required this.roleCode,
    required this.mustChangePassword,
    required this.expiresAt,
  });

  final String userId;
  final String fullName;
  final String sessionId;
  final String roleCode;
  final bool mustChangePassword;
  final DateTime expiresAt;
}
