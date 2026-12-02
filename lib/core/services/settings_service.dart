import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import 'audit_service.dart';

class AuthSecurityPolicy {
  const AuthSecurityPolicy({
    required this.maxFailedAttempts,
    required this.lockDuration,
    required this.inactivityTimeout,
    required this.sessionDuration,
  });

  final int maxFailedAttempts;
  final Duration lockDuration;
  final Duration inactivityTimeout;
  final Duration sessionDuration;
}

/// Manages versioned system settings and security policy lookups.
class SettingsService {
  SettingsService(this._db, {AuditService? auditService})
      : _audit = auditService ?? AuditService(_db);

  final AppDatabase _db;
  final AuditService _audit;
  static const _uuid = Uuid();

  Future<int> getInt(String key, {required int defaultValue}) async {
    final row = await (_db.select(_db.systemSettings)
          ..where((s) => s.settingKey.equals(key)))
        .getSingleOrNull();

    if (row == null) return defaultValue;
    return int.tryParse(row.settingValue) ?? defaultValue;
  }

  Future<AuthSecurityPolicy> getAuthSecurityPolicy() async {
    final maxAttempts =
        await getInt('auth.max_failed_attempts', defaultValue: 5);
    final lockMinutes =
        await getInt('auth.lock_duration_minutes', defaultValue: 15);
    final inactivityMinutes =
        await getInt('auth.inactivity_timeout_minutes', defaultValue: 30);
    final sessionHours =
        await getInt('auth.session_duration_hours', defaultValue: 8);

    return AuthSecurityPolicy(
      maxFailedAttempts: maxAttempts > 0 ? maxAttempts : 5,
      lockDuration: Duration(minutes: lockMinutes > 0 ? lockMinutes : 15),
      inactivityTimeout:
          Duration(minutes: inactivityMinutes > 0 ? inactivityMinutes : 30),
      sessionDuration: Duration(hours: sessionHours > 0 ? sessionHours : 8),
    );
  }

  Future<void> updateSetting({
    required String settingKey,
    required String newValue,
    required String updatedByUserId,
    String? reason,
  }) async {
    final trimmedValue = newValue.trim();
    if (trimmedValue.isEmpty) {
      throw ArgumentError('Setting value cannot be empty.');
    }

    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final actor = await (_db.select(_db.staffUsers)
            ..where((u) => u.id.equals(updatedByUserId)))
          .getSingleOrNull();

      if (actor == null || actor.accountStatus != 'ACTIVE') {
        throw StateError('An active Super Admin account is required.');
      }

      final superAdminRole = await (_db.select(_db.userRoles)
            ..where((r) =>
                r.roleCode.equals('SUPER_ADMIN') & r.isActive.equals(true)))
          .getSingleOrNull();

      if (superAdminRole == null || actor.roleId != superAdminRole.id) {
        throw StateError('Only a Super Admin can modify system settings.');
      }

      final existing = await (_db.select(_db.systemSettings)
            ..where((s) => s.settingKey.equals(settingKey)))
          .getSingleOrNull();

      if (existing == null) {
        throw StateError('Setting $settingKey does not exist.');
      }

      if (existing.valueType == 'INT') {
        final parsed = int.tryParse(trimmedValue);
        if (parsed == null || parsed <= 0) {
          throw ArgumentError(
            'Setting $settingKey requires a positive integer.',
          );
        }
      }

      final nextVersion = existing.version + 1;

      await (_db.update(_db.systemSettings)
            ..where((s) => s.id.equals(existing.id)))
          .write(
        SystemSettingsCompanion(
          settingValue: Value(trimmedValue),
          version: Value(nextVersion),
          updatedBy: Value(updatedByUserId),
          updatedAt: Value(now),
        ),
      );

      await _db.into(_db.systemSettingVersions).insert(
            SystemSettingVersionsCompanion.insert(
              id: _uuid.v4(),
              settingId: existing.id,
              settingKey: existing.settingKey,
              version: nextVersion,
              previousValue: Value(existing.settingValue),
              newValue: trimmedValue,
              reason: Value(reason?.trim()),
              changedBy: Value(updatedByUserId),
              changedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'SETTING_UPDATED',
        entityType: 'SYSTEM_SETTING',
        entityId: existing.id,
        actorUserId: updatedByUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Updated setting $settingKey to v$nextVersion.',
        beforeData: {
          'settingKey': existing.settingKey,
          'value': existing.settingValue,
          'version': existing.version,
        },
        afterData: {
          'settingKey': existing.settingKey,
          'value': trimmedValue,
          'version': nextVersion,
        },
        reason: reason?.trim(),
        createdAt: now,
      );
    });
  }
}
