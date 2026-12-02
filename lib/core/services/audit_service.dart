import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

/// Append-only central audit logger for security and operational events.
class AuditService {
  AuditService(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<void> logEvent({
    required String eventType,
    required String entityType,
    required String entityId,
    String? actorUserId,
    String? actorRoleCode,
    required String summary,
    Map<String, Object?>? beforeData,
    Map<String, Object?>? afterData,
    String? reason,
    DateTime? createdAt,
  }) async {
    await _db.into(_db.auditLogs).insert(
          AuditLogsCompanion.insert(
            id: _uuid.v4(),
            eventType: eventType,
            entityType: entityType,
            entityId: entityId,
            actorUserId: Value(actorUserId),
            actorRoleCode: Value(actorRoleCode),
            summary: summary,
            beforeJson: Value(beforeData == null ? null : jsonEncode(beforeData)),
            afterJson: Value(afterData == null ? null : jsonEncode(afterData)),
            reason: Value(reason),
            createdAt: (createdAt ?? DateTime.now()).toUtc(),
          ),
        );
  }
}
