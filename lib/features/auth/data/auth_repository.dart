import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/password_service.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/settings_service.dart';

class AuthRepository {
  AuthRepository(
    this._db, {
    AuditService? auditService,
    SettingsService? settingsService,
  })  : _audit = auditService ?? AuditService(_db),
        _settings = settingsService ?? SettingsService(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SettingsService _settings;

  static const _uuid = Uuid();
  static const int _passwordHistoryDepth = 3;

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

  Future<StaffUser> _requireActiveSuperAdmin(String actorUserId) async {
    final actor = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(actorUserId)))
        .getSingleOrNull();

    if (actor == null || actor.accountStatus != 'ACTIVE') {
      throw StateError('An active Super Admin account is required.');
    }

    final superAdminRole = await _getRole('SUPER_ADMIN');
    if (actor.roleId != superAdminRole.id) {
      throw StateError('Only a Super Admin can perform this action.');
    }

    return actor;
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

      await _db.into(_db.passwordHistory).insert(
            PasswordHistoryCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              passwordHash: passwordHash,
              createdAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'SUPER_ADMIN_INITIALIZED',
        entityType: 'STAFF_USER',
        entityId: userId,
        actorUserId: userId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Initial Super Admin account created.',
        afterData: {
          'loginId': normalizedLoginId,
          'fullName': fullName.trim(),
        },
        createdAt: now,
      );
    });
  }

  Future<String> createAdmin({
    required String createdByUserId,
    required String loginId,
    required String fullName,
    required String password,
    String? mobileNumber,
    String? email,
    bool requirePasswordChange = true,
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
    final userId = _uuid.v4();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(createdByUserId);
      final adminRole = await _getRole('ADMIN');

      final duplicate = await (_db.select(_db.staffUsers)
            ..where((u) =>
                u.loginIdNormalized.equals(normalizedLoginId)))
          .getSingleOrNull();

      if (duplicate != null) {
        throw StateError('This login ID is already in use.');
      }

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
              mustChangePassword: Value(requirePasswordChange),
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

      await _db.into(_db.passwordHistory).insert(
            PasswordHistoryCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              passwordHash: passwordHash,
              createdAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'ADMIN_CREATED',
        entityType: 'STAFF_USER',
        entityId: userId,
        actorUserId: createdByUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Admin account $normalizedLoginId created.',
        afterData: {
          'loginId': normalizedLoginId,
          'fullName': fullName.trim(),
          'requirePasswordChange': requirePasswordChange,
        },
        createdAt: now,
      );
    });

    return userId;
  }

  Future<List<AdminAccountSummary>> listAdminAccounts({
    required String requestedByUserId,
  }) async {
    await _requireActiveSuperAdmin(requestedByUserId);
    final adminRole = await _getRole('ADMIN');

    final rows = await (_db.select(_db.staffUsers)
          ..where((u) => u.roleId.equals(adminRole.id))
          ..orderBy([(u) => OrderingTerm.asc(u.fullName)]))
        .get();

    return rows
        .map(
          (u) => AdminAccountSummary(
            userId: u.id,
            loginId: u.loginId ?? u.employeeCode,
            fullName: u.fullName,
            mobileNumber: u.mobileNumber,
            email: u.email,
            accountStatus: u.accountStatus,
            mustChangePassword: u.mustChangePassword,
            lastLoginAt: u.lastLoginAt,
            createdAt: u.createdAt,
          ),
        )
        .toList();
  }

  Future<void> updateAdminAccount({
    required String updatedByUserId,
    required String targetUserId,
    required String fullName,
    String? mobileNumber,
    String? email,
  }) async {
    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(updatedByUserId);
      final adminRole = await _getRole('ADMIN');

      final target = await (_db.select(_db.staffUsers)
            ..where((u) => u.id.equals(targetUserId)))
          .getSingleOrNull();

      if (target == null || target.roleId != adminRole.id) {
        throw StateError('Target Admin account not found.');
      }

      await (_db.update(_db.staffUsers)
            ..where((u) => u.id.equals(targetUserId)))
          .write(
        StaffUsersCompanion(
          fullName: Value(fullName.trim()),
          mobileNumber: Value(mobileNumber?.trim()),
          email: Value(email?.trim()),
          updatedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: 'ADMIN_UPDATED',
        entityType: 'STAFF_USER',
        entityId: targetUserId,
        actorUserId: updatedByUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Admin account ${target.loginIdNormalized} updated.',
        beforeData: {
          'fullName': target.fullName,
          'mobileNumber': target.mobileNumber,
          'email': target.email,
        },
        afterData: {
          'fullName': fullName.trim(),
          'mobileNumber': mobileNumber?.trim(),
          'email': email?.trim(),
        },
        createdAt: now,
      );
    });
  }

  Future<void> setAdminAccountStatus({
    required String updatedByUserId,
    required String targetUserId,
    required bool isActive,
    String? reason,
  }) async {
    final now = DateTime.now().toUtc();
    final newStatus = isActive ? 'ACTIVE' : 'INACTIVE';

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(updatedByUserId);
      final adminRole = await _getRole('ADMIN');

      final target = await (_db.select(_db.staffUsers)
            ..where((u) => u.id.equals(targetUserId)))
          .getSingleOrNull();

      if (target == null || target.roleId != adminRole.id) {
        throw StateError('Target Admin account not found.');
      }

      if (target.accountStatus == newStatus) return;

      await (_db.update(_db.staffUsers)
            ..where((u) => u.id.equals(targetUserId)))
          .write(
        StaffUsersCompanion(
          accountStatus: Value(newStatus),
          updatedAt: Value(now),
        ),
      );

      if (!isActive) {
        await (_db.update(_db.userSessions)
              ..where((s) =>
                  s.userId.equals(targetUserId) & s.isActive.equals(true)))
            .write(
          UserSessionsCompanion(
            isActive: const Value(false),
            revokedAt: Value(now),
            revokedReason: const Value('ACCOUNT_DEACTIVATED'),
          ),
        );
      }

      await _audit.logEvent(
        eventType: isActive ? 'ADMIN_ACTIVATED' : 'ADMIN_DEACTIVATED',
        entityType: 'STAFF_USER',
        entityId: targetUserId,
        actorUserId: updatedByUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary:
            'Admin account ${target.loginIdNormalized} status changed to $newStatus.',
        beforeData: {'accountStatus': target.accountStatus},
        afterData: {'accountStatus': newStatus},
        reason: reason?.trim(),
        createdAt: now,
      );
    });
  }

  Future<void> resetAdminPassword({
    required String resetByUserId,
    required String targetUserId,
    required String newPassword,
    bool requirePasswordChange = true,
  }) async {
    if (!PasswordService.isPasswordPolicyValid(newPassword)) {
      throw ArgumentError('Password does not meet the password policy.');
    }

    final newHash = await PasswordService.hashPassword(newPassword);
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(resetByUserId);
      final adminRole = await _getRole('ADMIN');

      final target = await (_db.select(_db.staffUsers)
            ..where((u) => u.id.equals(targetUserId)))
          .getSingleOrNull();

      if (target == null || target.roleId != adminRole.id) {
        throw StateError('Target Admin account not found.');
      }

      await (_db.update(_db.staffUsers)
            ..where((u) => u.id.equals(targetUserId)))
          .write(
        StaffUsersCompanion(
          passwordHash: Value(newHash),
          mustChangePassword: Value(requirePasswordChange),
          passwordChangedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final security = await (_db.select(_db.userSecuritySettings)
            ..where((s) => s.userId.equals(targetUserId)))
          .getSingleOrNull();

      await _saveSecuritySettings(
        userId: targetUserId,
        failedAttemptCount: 0,
        lockedUntil: null,
        lastLoginAt: security?.lastLoginAt,
        passwordChangedAt: now,
        passwordResetAt: now,
        now: now,
      );

      await (_db.update(_db.userSessions)
            ..where((s) =>
                s.userId.equals(targetUserId) & s.isActive.equals(true)))
          .write(
        UserSessionsCompanion(
          isActive: const Value(false),
          revokedAt: Value(now),
          revokedReason: const Value('PASSWORD_RESET_BY_SUPER_ADMIN'),
        ),
      );

      await _db.into(_db.passwordHistory).insert(
            PasswordHistoryCompanion.insert(
              id: _uuid.v4(),
              userId: targetUserId,
              passwordHash: newHash,
              createdAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'ADMIN_PASSWORD_RESET',
        entityType: 'STAFF_USER',
        entityId: targetUserId,
        actorUserId: resetByUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Admin password reset by Super Admin.',
        createdAt: now,
      );
    });
  }

  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!PasswordService.isPasswordPolicyValid(newPassword)) {
      throw ArgumentError('New password does not meet the password policy.');
    }

    final user = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();

    if (user == null || user.accountStatus != 'ACTIVE') {
      throw StateError('Active user account not found.');
    }

    final validCurrent = await PasswordService.verifyPassword(
      password: currentPassword,
      storedHash: user.passwordHash,
    );

    if (!validCurrent) {
      throw ArgumentError('Current password is incorrect.');
    }

    final recentHistory = await (_db.select(_db.passwordHistory)
          ..where((h) => h.userId.equals(userId))
          ..orderBy([(h) => OrderingTerm.desc(h.createdAt)])
          ..limit(_passwordHistoryDepth))
        .get();

    for (final entry in recentHistory) {
      if (await PasswordService.verifyPassword(
        password: newPassword,
        storedHash: entry.passwordHash,
      )) {
        throw ArgumentError(
          'New password cannot reuse any of your last '
          '$_passwordHistoryDepth passwords.',
        );
      }
    }

    final newHash = await PasswordService.hashPassword(newPassword);
    final now = DateTime.now().toUtc();
    final roleCode = await _getRoleCode(user.roleId);

    await _db.transaction(() async {
      await (_db.update(_db.staffUsers)..where((u) => u.id.equals(userId)))
          .write(
        StaffUsersCompanion(
          passwordHash: Value(newHash),
          mustChangePassword: const Value(false),
          passwordChangedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final security = await (_db.select(_db.userSecuritySettings)
            ..where((s) => s.userId.equals(userId)))
          .getSingleOrNull();

      await _saveSecuritySettings(
        userId: userId,
        failedAttemptCount: security?.failedAttemptCount ?? 0,
        lockedUntil: security?.lockedUntil,
        lastLoginAt: security?.lastLoginAt,
        passwordChangedAt: now,
        passwordResetAt: security?.passwordResetAt,
        now: now,
      );

      await _db.into(_db.passwordHistory).insert(
            PasswordHistoryCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              passwordHash: newHash,
              createdAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'PASSWORD_CHANGED',
        entityType: 'STAFF_USER',
        entityId: userId,
        actorUserId: userId,
        actorRoleCode: roleCode,
        summary: 'User changed their password.',
        createdAt: now,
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
    final policy = await _settings.getAuthSecurityPolicy();

    final user = await (_db.select(_db.staffUsers)
          ..where((u) =>
              u.loginIdNormalized.equals(normalizedLoginId)))
        .getSingleOrNull();

    // Uniform error message for missing or inactive accounts prevents enumeration.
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
      await _db.transaction(() async {
        await _recordLoginAttempt(
          loginId: loginId,
          normalizedLoginId: normalizedLoginId,
          userId: user.id,
          status: 'FAILED',
          reason: 'ACCOUNT_INACTIVE',
          deviceIdentifier: deviceIdentifier,
          attemptedAt: now,
        );

        await _audit.logEvent(
          eventType: 'LOGIN_REJECTED_INACTIVE',
          entityType: 'STAFF_USER',
          entityId: user.id,
          actorUserId: user.id,
          summary: 'Login attempted on inactive account $normalizedLoginId.',
          createdAt: now,
        );
      });

      return AuthResult.failure('Invalid login ID or password.');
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
      final lockedUntil = failedCount >= policy.maxFailedAttempts
          ? now.add(policy.lockDuration)
          : null;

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

        if (lockedUntil != null) {
          await _audit.logEvent(
            eventType: 'ACCOUNT_LOCKED',
            entityType: 'STAFF_USER',
            entityId: user.id,
            actorUserId: user.id,
            summary:
                'Account $normalizedLoginId locked after $failedCount failed attempts.',
            createdAt: now,
          );
        }
      });

      if (lockedUntil != null) {
        return AuthResult.failure(
          'Too many failed attempts. Account locked for '
          '${policy.lockDuration.inMinutes} minutes.',
        );
      }

      return AuthResult.failure('Invalid login ID or password.');
    }

    final token = _generateSessionToken();
    final tokenHash = _hashSessionToken(token);
    final sessionId = _uuid.v4();
    final expiresAt = now.add(policy.sessionDuration);
    final roleCode = await _getRoleCode(user.roleId);

    await _db.transaction(() async {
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

      await _audit.logEvent(
        eventType: 'LOGIN_SUCCESS',
        entityType: 'USER_SESSION',
        entityId: sessionId,
        actorUserId: user.id,
        actorRoleCode: roleCode,
        summary: 'User $normalizedLoginId signed in.',
        createdAt: now,
      );
    });

    return AuthResult.success(
      userId: user.id,
      fullName: user.fullName,
      roleCode: roleCode,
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
    Duration? inactivityTimeout,
  }) async {
    if (userId.isEmpty || sessionId.isEmpty || sessionToken.isEmpty) {
      return null;
    }

    final effectiveTimeout =
        inactivityTimeout ?? (await _settings.getAuthSecurityPolicy()).inactivityTimeout;

    if (effectiveTimeout <= Duration.zero) {
      throw ArgumentError.value(
        effectiveTimeout,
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
        now.difference(session.lastActivityAt) >= effectiveTimeout;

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

    return _db.transaction(() async {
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

      if (updated > 0) {
        await _audit.logEvent(
          eventType: 'SESSION_REVOKED',
          entityType: 'USER_SESSION',
          entityId: userId,
          actorUserId: userId,
          summary: 'Session revoked ($reason).',
          reason: reason,
          createdAt: now,
        );
      }

      return updated > 0;
    });
  }
}

class AdminAccountSummary {
  const AdminAccountSummary({
    required this.userId,
    required this.loginId,
    required this.fullName,
    required this.mobileNumber,
    required this.email,
    required this.accountStatus,
    required this.mustChangePassword,
    required this.lastLoginAt,
    required this.createdAt,
  });

  final String userId;
  final String loginId;
  final String fullName;
  final String? mobileNumber;
  final String? email;
  final String accountStatus;
  final bool mustChangePassword;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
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
