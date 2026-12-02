import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/settings_service.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/admin_models.dart';

class AdministrationRepository {
  AdministrationRepository(
    this._db, {
    AuditService? auditService,
    SettingsService? settingsService,
    AuthRepository? authRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _settings = settingsService ?? SettingsService(_db),
        _auth = authRepository ?? AuthRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SettingsService _settings;
  final AuthRepository _auth;

  static const _uuid = Uuid();

  Future<StaffUser> _requireActiveAdminOrSuper(String userId) async {
    final actor = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (actor == null || actor.accountStatus != 'ACTIVE') {
      throw StateError('An active administrator account is required.');
    }
    return actor;
  }

  Future<String> _getRoleCode(String roleId) async {
    final role = await (_db.select(_db.userRoles)
          ..where((r) => r.id.equals(roleId)))
        .getSingle();
    return role.roleCode;
  }

  Future<StaffUser> _requireActiveSuperAdmin(String userId) async {
    final actor = await _requireActiveAdminOrSuper(userId);
    final roleCode = await _getRoleCode(actor.roleId);
    if (roleCode != 'SUPER_ADMIN') {
      throw StateError('Only a Super Admin can perform this action.');
    }
    return actor;
  }

  // ── Staff / Admin Accounts ───────────────────────────────────────────────

  Future<List<StaffAdminView>> listStaffAccounts() async {
    final users = await (_db.select(_db.staffUsers)
          ..orderBy([(u) => OrderingTerm.asc(u.createdAt)]))
        .get();
    final roles = await _db.select(_db.userRoles).get();
    final roleMap = {for (final r in roles) r.id: r};

    return users.map((u) {
      final role = roleMap[u.roleId];
      return StaffAdminView(
        id: u.id,
        employeeCode: u.employeeCode,
        loginId: u.loginId ?? u.employeeCode,
        fullName: u.fullName,
        roleCode: role?.roleCode ?? 'ADMIN',
        roleName: role?.roleName ?? 'Administrator',
        accountStatus: u.accountStatus,
        mustChangePassword: u.mustChangePassword,
        failedLoginAttempts: u.failedLoginAttempts,
        mobileNumber: u.mobileNumber,
        email: u.email,
        lastLoginAt: u.lastLoginAt,
        createdAt: u.createdAt,
      );
    }).toList();
  }

  Future<String> createAdmin({
    required String actorUserId,
    required String loginId,
    required String fullName,
    required String temporaryPassword,
    String? mobileNumber,
    String? email,
  }) {
    return _auth.createAdmin(
      createdByUserId: actorUserId,
      loginId: loginId,
      fullName: fullName,
      password: temporaryPassword,
      mobileNumber: mobileNumber,
      email: email,
    );
  }

  Future<void> setAdminAccountStatus({
    required String actorUserId,
    required String targetUserId,
    required String status,
    String? reason,
  }) {
    return _auth.setAdminAccountStatus(
      updatedByUserId: actorUserId,
      targetUserId: targetUserId,
      isActive: status.toUpperCase() == 'ACTIVE',
      reason: reason,
    );
  }

  Future<void> resetAdminPassword({
    required String actorUserId,
    required String targetUserId,
    required String temporaryPassword,
    String? reason,
  }) {
    return _auth.resetAdminPassword(
      resetByUserId: actorUserId,
      targetUserId: targetUserId,
      newPassword: temporaryPassword,
    );
  }

  // ── System Settings ──────────────────────────────────────────────────────

  Future<List<SystemSettingView>> listSettings() async {
    final settings = await (_db.select(_db.systemSettings)
          ..orderBy([
            (s) => OrderingTerm.asc(s.category),
            (s) => OrderingTerm.asc(s.settingKey),
          ]))
        .get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    return settings
        .map(
          (s) => SystemSettingView(
            id: s.id,
            settingKey: s.settingKey,
            category: s.category,
            settingValue: s.settingValue,
            valueType: s.valueType,
            version: s.version,
            description: s.description,
            updatedByName: s.updatedBy == null ? null : userMap[s.updatedBy!],
            updatedAt: s.updatedAt,
          ),
        )
        .toList();
  }

  Future<List<SystemSettingVersionView>> getSettingVersions(
    String settingId,
  ) async {
    final versions = await (_db.select(_db.systemSettingVersions)
          ..where((v) => v.settingId.equals(settingId))
          ..orderBy([(v) => OrderingTerm.desc(v.version)]))
        .get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    return versions
        .map(
          (v) => SystemSettingVersionView(
            id: v.id,
            settingKey: v.settingKey,
            version: v.version,
            previousValue: v.previousValue,
            newValue: v.newValue,
            reason: v.reason,
            changedByName: v.changedBy == null ? null : userMap[v.changedBy!],
            changedAt: v.changedAt,
          ),
        )
        .toList();
  }

  Future<void> updateSetting({
    required String settingKey,
    required String newValue,
    required String updatedByUserId,
    String? reason,
  }) {
    return _settings.updateSetting(
      settingKey: settingKey,
      newValue: newValue,
      updatedByUserId: updatedByUserId,
      reason: reason,
    );
  }

  // ── Maker-Checker Approval Rules & Requests ──────────────────────────────

  Future<List<ApprovalRuleView>> listApprovalRules() async {
    final rules = await (_db.select(_db.approvalRules)
          ..orderBy([(r) => OrderingTerm.asc(r.actionType)]))
        .get();
    return rules
        .map(
          (r) => ApprovalRuleView(
            id: r.id,
            actionType: r.actionType,
            requiresSuperAdmin: r.requiresSuperAdmin,
            thresholdPaise: r.thresholdPaise,
            isActive: r.isActive,
          ),
        )
        .toList();
  }

  Future<void> updateApprovalRule({
    required String ruleId,
    required bool requiresSuperAdmin,
    int? thresholdPaise,
    required bool isActive,
    required String actorUserId,
    String? reason,
  }) async {
    await _db.transaction(() async {
      await _requireActiveSuperAdmin(actorUserId);
      final existing = await (_db.select(_db.approvalRules)
            ..where((r) => r.id.equals(ruleId)))
          .getSingleOrNull();
      if (existing == null) {
        throw StateError('Approval rule not found.');
      }

      await (_db.update(_db.approvalRules)..where((r) => r.id.equals(ruleId)))
          .write(
        ApprovalRulesCompanion(
          requiresSuperAdmin: Value(requiresSuperAdmin),
          thresholdPaise: Value(thresholdPaise),
          isActive: Value(isActive),
        ),
      );

      await _audit.logEvent(
        eventType: 'APPROVAL_RULE_UPDATED',
        entityType: 'APPROVAL_RULE',
        entityId: ruleId,
        actorUserId: actorUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary: 'Updated approval rule ${existing.actionType}.',
        beforeData: {
          'requiresSuperAdmin': existing.requiresSuperAdmin,
          'thresholdPaise': existing.thresholdPaise,
          'isActive': existing.isActive,
        },
        afterData: {
          'requiresSuperAdmin': requiresSuperAdmin,
          'thresholdPaise': thresholdPaise,
          'isActive': isActive,
        },
        reason: reason?.trim(),
      );
    });
  }

  Future<List<ApprovalRequestView>> listApprovalRequests({
    String? status,
  }) async {
    var query = _db.select(_db.approvalRequests)
      ..orderBy([(r) => OrderingTerm.desc(r.requestedAt)]);
    if (status != null && status.isNotEmpty) {
      query = query..where((r) => r.status.equals(status));
    }
    final rows = await query.get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    return rows
        .map(
          (r) => ApprovalRequestView(
            id: r.id,
            actionType: r.actionType,
            sourceType: r.sourceType,
            sourceId: r.sourceId,
            requestedBy: r.requestedBy,
            requestedByName: userMap[r.requestedBy] ?? r.requestedBy,
            requestedAt: r.requestedAt,
            requestReason: r.requestReason,
            status: r.status,
            decidedBy: r.decidedBy,
            decidedByName: r.decidedBy == null ? null : userMap[r.decidedBy!],
            decidedAt: r.decidedAt,
            decisionReason: r.decisionReason,
          ),
        )
        .toList();
  }

  Future<String> createApprovalRequest({
    required String actionType,
    required String sourceType,
    required String sourceId,
    required String requestedByUserId,
    required String requestReason,
  }) async {
    if (requestReason.trim().isEmpty) {
      throw ArgumentError('Request reason is required.');
    }
    final id = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final actor = await _requireActiveAdminOrSuper(requestedByUserId);
      final roleCode = await _getRoleCode(actor.roleId);

      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: id,
              actionType: actionType,
              sourceType: sourceType,
              sourceId: sourceId,
              requestedBy: requestedByUserId,
              requestedAt: now,
              requestReason: requestReason.trim(),
              status: const Value('PENDING'),
            ),
          );

      await _db.into(_db.approvalActions).insert(
            ApprovalActionsCompanion.insert(
              id: _uuid.v4(),
              approvalRequestId: id,
              action: 'SUBMITTED',
              actorUserId: requestedByUserId,
              reason: Value(requestReason.trim()),
              actedAt: now,
            ),
          );

      await _db.into(_db.notifications).insert(
            NotificationsCompanion.insert(
              id: _uuid.v4(),
              title: 'Approval Request: $actionType',
              message:
                  '${actor.fullName} requested $actionType for $sourceType ($sourceId).',
              notificationType: 'APPROVAL',
              severity: const Value('WARN'),
              sourceType: Value(sourceType),
              sourceId: Value(sourceId),
              targetRoleCode: const Value('SUPER_ADMIN'),
              createdAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'APPROVAL_REQUEST_CREATED',
        entityType: 'APPROVAL_REQUEST',
        entityId: id,
        actorUserId: requestedByUserId,
        actorRoleCode: roleCode,
        summary: 'Submitted approval request $actionType for $sourceType:$sourceId.',
        reason: requestReason.trim(),
        createdAt: now,
      );
    });

    return id;
  }

  Future<void> decideApprovalRequest({
    required String requestId,
    required String decision,
    required String decidedByUserId,
    required String reason,
  }) async {
    final normalized = decision.toUpperCase();
    if (normalized != 'APPROVED' && normalized != 'REJECTED') {
      throw ArgumentError('Decision must be APPROVED or REJECTED.');
    }
    if (reason.trim().isEmpty) {
      throw ArgumentError('A mandatory decision reason is required.');
    }

    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final actor = await _requireActiveAdminOrSuper(decidedByUserId);
      final roleCode = await _getRoleCode(actor.roleId);

      final req = await (_db.select(_db.approvalRequests)
            ..where((r) => r.id.equals(requestId)))
          .getSingleOrNull();
      if (req == null) {
        throw StateError('Approval request not found.');
      }
      if (req.status != 'PENDING') {
        throw StateError(
          'Approval request is already ${req.status} and is immutable.',
        );
      }
      if (req.requestedBy == decidedByUserId) {
        throw StateError(
          'Maker-checker violation: requester cannot decide their own request.',
        );
      }

      final rule = await (_db.select(_db.approvalRules)
            ..where((r) =>
                r.actionType.equals(req.actionType) & r.isActive.equals(true)))
          .getSingleOrNull();

      if ((rule == null || rule.requiresSuperAdmin) &&
          roleCode != 'SUPER_ADMIN') {
        throw StateError(
          'Only a Super Admin can decide ${req.actionType} approval requests.',
        );
      }

      await (_db.update(_db.approvalRequests)
            ..where((r) => r.id.equals(requestId)))
          .write(
        ApprovalRequestsCompanion(
          status: Value(normalized),
          decidedBy: Value(decidedByUserId),
          decidedAt: Value(now),
          decisionReason: Value(reason.trim()),
        ),
      );

      await _db.into(_db.approvalActions).insert(
            ApprovalActionsCompanion.insert(
              id: _uuid.v4(),
              approvalRequestId: requestId,
              action: normalized,
              actorUserId: decidedByUserId,
              reason: Value(reason.trim()),
              actedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'APPROVAL_REQUEST_$normalized',
        entityType: 'APPROVAL_REQUEST',
        entityId: requestId,
        actorUserId: decidedByUserId,
        actorRoleCode: roleCode,
        summary: '$normalized approval request ${req.actionType}.',
        beforeData: {'status': req.status},
        afterData: {'status': normalized, 'decidedBy': decidedByUserId},
        reason: reason.trim(),
        createdAt: now,
      );
    });
  }

  // ── Audit Logs (Append-Only) ─────────────────────────────────────────────

  Future<List<AuditLogView>> listAuditLogs({
    String? eventType,
    String? entityType,
    String? searchQuery,
    int limit = 150,
  }) async {
    var query = _db.select(_db.auditLogs)
      ..orderBy([(a) => OrderingTerm.desc(a.createdAt)])
      ..limit(limit);

    if (eventType != null && eventType.isNotEmpty) {
      query = query..where((a) => a.eventType.equals(eventType));
    }
    if (entityType != null && entityType.isNotEmpty) {
      query = query..where((a) => a.entityType.equals(entityType));
    }

    final rows = await query.get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    final q = searchQuery?.trim().toLowerCase() ?? '';
    return rows
        .where((r) {
          if (q.isEmpty) return true;
          return r.summary.toLowerCase().contains(q) ||
              r.eventType.toLowerCase().contains(q) ||
              r.entityType.toLowerCase().contains(q) ||
              r.entityId.toLowerCase().contains(q);
        })
        .map(
          (r) => AuditLogView(
            id: r.id,
            eventType: r.eventType,
            entityType: r.entityType,
            entityId: r.entityId,
            actorUserId: r.actorUserId,
            actorName: r.actorUserId == null ? null : userMap[r.actorUserId!],
            actorRoleCode: r.actorRoleCode,
            summary: r.summary,
            beforeJson: r.beforeJson,
            afterJson: r.afterJson,
            reason: r.reason,
            createdAt: r.createdAt,
          ),
        )
        .toList();
  }

  // ── Notifications, Application Logs & Data Archives ──────────────────────

  Future<String> createNotification({
    required String title,
    required String message,
    String notificationType = 'INFO',
    String severity = 'INFO',
    String? sourceType,
    String? sourceId,
    String? targetRoleCode,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.notifications).insert(
          NotificationsCompanion.insert(
            id: id,
            title: title,
            message: message,
            notificationType: notificationType,
            severity: Value(severity),
            sourceType: Value(sourceType),
            sourceId: Value(sourceId),
            targetRoleCode: Value(targetRoleCode),
            createdAt: DateTime.now().toUtc(),
          ),
        );
    return id;
  }

  Future<List<NotificationView>> listNotificationsForUser(
    String userId, {
    String? roleCode,
  }) async {
    final rows = await (_db.select(_db.notifications)
          ..orderBy([(n) => OrderingTerm.desc(n.createdAt)])
          ..limit(100))
        .get();

    final reads = await (_db.select(_db.notificationReads)
          ..where((r) => r.userId.equals(userId)))
        .get();
    final readMap = {for (final r in reads) r.notificationId: r.readAt};

    return rows
        .where((n) =>
            n.targetRoleCode == null ||
            roleCode == null ||
            n.targetRoleCode == roleCode)
        .map(
          (n) => NotificationView(
            id: n.id,
            title: n.title,
            message: n.message,
            notificationType: n.notificationType,
            severity: n.severity,
            sourceType: n.sourceType,
            sourceId: n.sourceId,
            targetRoleCode: n.targetRoleCode,
            createdAt: n.createdAt,
            isRead: readMap.containsKey(n.id),
            readAt: readMap[n.id],
          ),
        )
        .toList();
  }

  Future<void> markNotificationRead({
    required String notificationId,
    required String userId,
  }) async {
    final existing = await (_db.select(_db.notificationReads)
          ..where((r) =>
              r.notificationId.equals(notificationId) &
              r.userId.equals(userId)))
        .getSingleOrNull();
    if (existing != null) return;

    await _db.into(_db.notificationReads).insert(
          NotificationReadsCompanion.insert(
            id: _uuid.v4(),
            notificationId: notificationId,
            userId: userId,
            readAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<void> logApplicationEvent({
    required String level,
    required String module,
    required String message,
    String? stackTrace,
  }) async {
    final normalized = level.toUpperCase();
    if (!const {'INFO', 'WARN', 'ERROR', 'FATAL'}.contains(normalized)) {
      throw ArgumentError('Invalid log level: $level');
    }
    await _db.into(_db.applicationLogs).insert(
          ApplicationLogsCompanion.insert(
            id: _uuid.v4(),
            level: normalized,
            module: module,
            message: message,
            stackTrace: Value(stackTrace),
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<List<ApplicationLogView>> listApplicationLogs({
    String? level,
    int limit = 100,
  }) async {
    var query = _db.select(_db.applicationLogs)
      ..orderBy([(l) => OrderingTerm.desc(l.createdAt)])
      ..limit(limit);
    if (level != null && level.isNotEmpty) {
      query = query..where((l) => l.level.equals(level));
    }
    final rows = await query.get();
    return rows
        .map(
          (l) => ApplicationLogView(
            id: l.id,
            level: l.level,
            module: l.module,
            message: l.message,
            stackTrace: l.stackTrace,
            createdAt: l.createdAt,
          ),
        )
        .toList();
  }

  Future<List<DataArchiveView>> listDataArchives() async {
    final rows = await (_db.select(_db.dataArchives)
          ..orderBy([(a) => OrderingTerm.desc(a.archivedAt)]))
        .get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};
    return rows
        .map(
          (a) => DataArchiveView(
            id: a.id,
            archiveType: a.archiveType,
            periodRange: a.periodRange,
            filePath: a.filePath,
            sha256Checksum: a.sha256Checksum,
            archivedByName: userMap[a.archivedBy] ?? a.archivedBy,
            archivedAt: a.archivedAt,
          ),
        )
        .toList();
  }
}
