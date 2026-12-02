import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../domain/backup_models.dart';
import 'backup_crypto_service.dart';

class _RawSqliteUser implements QueryExecutorUser {
  const _RawSqliteUser(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

class BackupRepository {
  BackupRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
    BackupCryptoService? cryptoService,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _crypto = cryptoService ?? BackupCryptoService();

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;
  final BackupCryptoService _crypto;

  static const _uuid = Uuid();

  Future<StaffUser> _requireActiveSuperAdmin(String userId) async {
    final actor = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (actor == null || actor.accountStatus != 'ACTIVE') {
      throw StateError('An active Super Admin account is required.');
    }

    final role = await (_db.select(_db.userRoles)
          ..where((r) => r.id.equals(actor.roleId)))
        .getSingleOrNull();
    if (role == null || role.roleCode != 'SUPER_ADMIN') {
      throw StateError('Only a Super Admin can perform backup & restore.');
    }
    return actor;
  }

  Future<void> _setSqliteUserVersion(File sqliteFile, int version) async {
    final executor = NativeDatabase(sqliteFile);
    try {
      await executor.ensureOpen(_RawSqliteUser(version));
      await executor.runCustom('PRAGMA user_version = $version', const []);
    } finally {
      await executor.close();
    }
  }

  Future<({String integrityCheck, int userVersion})> _inspectSqliteFile(
    File sqliteFile, {
    required int expectedSchemaVersion,
  }) async {
    final executor = NativeDatabase(sqliteFile);
    try {
      await executor.ensureOpen(_RawSqliteUser(expectedSchemaVersion));
      final integrityRows =
          await executor.runSelect('PRAGMA integrity_check', const []);
      final integrity = integrityRows.isEmpty
          ? 'unknown'
          : (integrityRows.first['integrity_check']?.toString() ?? 'unknown');

      final versionRows =
          await executor.runSelect('PRAGMA user_version', const []);
      final version = versionRows.isEmpty
          ? 0
          : (versionRows.first['user_version'] as num?)?.toInt() ?? 0;

      return (integrityCheck: integrity, userVersion: version);
    } finally {
      await executor.close();
    }
  }

  Future<BackupHistoryView> createBackup({
    required String actorUserId,
    required String passphrase,
    required Directory destinationDir,
    String backupType = 'MANUAL',
    String? notes,
  }) async {
    final actor = await _requireActiveSuperAdmin(actorUserId);
    if (!destinationDir.existsSync()) {
      await destinationDir.create(recursive: true);
    }

    final tempDir = await Directory.systemTemp.createTemp('armess_bak_');
    final snapshotFile = File(
      '${tempDir.path}${Platform.pathSeparator}snapshot.sqlite',
    );

    try {
      final escapedPath = snapshotFile.path.replaceAll("'", "''");
      await _db.customStatement("VACUUM INTO '$escapedPath'");
      await _setSqliteUserVersion(snapshotFile, _db.schemaVersion);

      final plainBytes = await snapshotFile.readAsBytes();
      final encryptedBytes = await _crypto.encryptDatabaseBytes(
        plainSqliteBytes: plainBytes,
        passphrase: passphrase,
        schemaVersion: _db.schemaVersion,
      );

      final now = DateTime.now().toUtc();
      final sha = crypto.sha256.convert(encryptedBytes).toString();
      final backupId = _uuid.v4();
      late final String backupCode;
      late final File outFile;

      await _db.transaction(() async {
        backupCode = await _sequences.nextCode('BAK', defaultPadLength: 6);
        outFile = File(
          '${destinationDir.path}${Platform.pathSeparator}armess_${backupCode.toLowerCase()}_${now.millisecondsSinceEpoch}.armessbak',
        );
        await outFile.writeAsBytes(encryptedBytes, flush: true);

        await _db.into(_db.backupHistory).insert(
              BackupHistoryCompanion.insert(
                id: backupId,
                backupCode: backupCode,
                backupType: backupType,
                filePath: outFile.path,
                fileSizeBytes: encryptedBytes.length,
                sha256Checksum: sha,
                schemaVersion: _db.schemaVersion,
                status: const Value('COMPLETED'),
                notes: Value(notes?.trim()),
                createdBy: actorUserId,
                createdAt: now,
              ),
            );

        await _audit.logEvent(
          eventType: 'BACKUP_CREATED',
          entityType: 'BACKUP',
          entityId: backupId,
          actorUserId: actorUserId,
          actorRoleCode: 'SUPER_ADMIN',
          summary: 'Created encrypted backup $backupCode ($backupType).',
          afterData: {
            'backupCode': backupCode,
            'filePath': outFile.path,
            'sha256': sha,
            'sizeBytes': encryptedBytes.length,
            'schemaVersion': _db.schemaVersion,
          },
          reason: notes?.trim(),
          createdAt: now,
        );
      });

      return BackupHistoryView(
        id: backupId,
        backupCode: backupCode,
        backupType: backupType,
        filePath: outFile.path,
        fileSizeBytes: encryptedBytes.length,
        sha256Checksum: sha,
        encryptionAlgorithm: 'AES-256-GCM',
        kdfAlgorithm: 'PBKDF2-HMAC-SHA256',
        schemaVersion: _db.schemaVersion,
        status: 'COMPLETED',
        notes: notes?.trim(),
        createdByName: actor.fullName,
        createdAt: now,
      );
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  }

  Future<BackupVerificationResult> verifyBackup({
    required String actorUserId,
    required File backupFile,
    required String passphrase,
    String? backupId,
  }) async {
    await _requireActiveSuperAdmin(actorUserId);
    if (!backupFile.existsSync()) {
      throw StateError('Backup file does not exist: ${backupFile.path}');
    }

    final encryptedBytes = await backupFile.readAsBytes();
    final actualFileSha = crypto.sha256.convert(encryptedBytes).toString();

    if (backupId != null) {
      final row = await (_db.select(_db.backupHistory)
            ..where((b) => b.id.equals(backupId)))
          .getSingleOrNull();
      if (row != null && row.sha256Checksum != actualFileSha) {
        throw StateError('Backup file SHA-256 checksum mismatch.');
      }
    }

    final decrypted = await _crypto.decryptDatabaseBytes(
      encryptedBytes: encryptedBytes,
      passphrase: passphrase,
    );

    final tempDir = await Directory.systemTemp.createTemp('armess_verify_');
    final tempSqlite = File(
      '${tempDir.path}${Platform.pathSeparator}verify.sqlite',
    );
    try {
      await tempSqlite.writeAsBytes(decrypted.sqliteBytes, flush: true);
      final inspection = await _inspectSqliteFile(
        tempSqlite,
        expectedSchemaVersion: decrypted.schemaVersion,
      );
      final isValid =
          inspection.integrityCheck == 'ok' && inspection.userVersion > 0;

      final now = DateTime.now().toUtc();
      if (backupId != null) {
        await _db.transaction(() async {
          await (_db.update(_db.backupHistory)
                ..where((b) => b.id.equals(backupId)))
              .write(
            BackupHistoryCompanion(
              status: Value(isValid ? 'VERIFIED' : 'FAILED'),
              verifiedAt: Value(now),
            ),
          );

          await _audit.logEvent(
            eventType: isValid ? 'BACKUP_VERIFIED' : 'BACKUP_VERIFY_FAILED',
            entityType: 'BACKUP',
            entityId: backupId,
            actorUserId: actorUserId,
            actorRoleCode: 'SUPER_ADMIN',
            summary:
                'Verified backup $backupId: integrity=${inspection.integrityCheck}, version=${inspection.userVersion}.',
            createdAt: now,
          );
        });
      }

      return BackupVerificationResult(
        isValid: isValid,
        schemaVersion: inspection.userVersion,
        integrityCheck: inspection.integrityCheck,
        sha256Checksum: actualFileSha,
      );
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  }

  /// Restores an encrypted backup safely after:
  /// 1. Super Admin + mandatory reason check
  /// 2. AES-256-GCM decryption + PRAGMA integrity_check & user_version validation
  /// 3. Pre-restore safety backup of [activeDbFile]
  /// 4. Closing active DB handle ([closeActiveDb]), swapping file, and reopening ([reopenDb])
  Future<RestoreHistoryView> restoreBackup({
    required String actorUserId,
    required File backupFile,
    required String passphrase,
    required String reason,
    required File activeDbFile,
    required Directory safetyDir,
    required Future<void> Function() closeActiveDb,
    required Future<AppDatabase> Function() reopenDb,
    String? backupId,
  }) async {
    final actor = await _requireActiveSuperAdmin(actorUserId);
    if (reason.trim().isEmpty) {
      throw ArgumentError('A mandatory reason is required to restore a backup.');
    }
    if (!backupFile.existsSync()) {
      throw StateError('Backup file not found: ${backupFile.path}');
    }

    final preRestoreVersion = _db.schemaVersion;
    final encryptedBytes = await backupFile.readAsBytes();
    final decrypted = await _crypto.decryptDatabaseBytes(
      encryptedBytes: encryptedBytes,
      passphrase: passphrase,
    );

    final tempDir = await Directory.systemTemp.createTemp('armess_restore_');
    final candidateFile = File(
      '${tempDir.path}${Platform.pathSeparator}candidate.sqlite',
    );

    try {
      await candidateFile.writeAsBytes(decrypted.sqliteBytes, flush: true);
      final inspection = await _inspectSqliteFile(
        candidateFile,
        expectedSchemaVersion: decrypted.schemaVersion,
      );

      if (inspection.integrityCheck != 'ok') {
        throw StateError(
          'Backup failed PRAGMA integrity_check: ${inspection.integrityCheck}',
        );
      }
      if (inspection.userVersion <= 0 ||
          inspection.userVersion > preRestoreVersion) {
        throw StateError(
          'Incompatible backup schema version ${inspection.userVersion} (current: $preRestoreVersion).',
        );
      }

      // Create pre-restore safety backup of active database
      if (!safetyDir.existsSync()) {
        await safetyDir.create(recursive: true);
      }
      final safetyFile = File(
        '${safetyDir.path}${Platform.pathSeparator}pre_restore_safety_${DateTime.now().toUtc().millisecondsSinceEpoch}.sqlite',
      );

      await closeActiveDb();
      if (activeDbFile.existsSync()) {
        await activeDbFile.copy(safetyFile.path);
      }

      // Swap active DB file with verified candidate
      await candidateFile.copy(activeDbFile.path);

      // Reopen database and record restore_history + audit_logs
      final restoredDb = await reopenDb();
      final now = DateTime.now().toUtc();
      final restoreId = _uuid.v4();
      final audit = AuditService(restoredDb);

      await restoredDb.transaction(() async {
        // Only link backupId if it exists in the restored backup's backup_history
        String? linkedBackupId;
        if (backupId != null) {
          final exists = await (restoredDb.select(restoredDb.backupHistory)
                ..where((b) => b.id.equals(backupId)))
              .getSingleOrNull();
          if (exists != null) {
            linkedBackupId = backupId;
          }
        }

        await restoredDb.into(restoredDb.restoreHistory).insert(
              RestoreHistoryCompanion.insert(
                id: restoreId,
                backupId: Value(linkedBackupId),
                sourceFilePath: backupFile.path,
                safetyBackupPath: safetyFile.path,
                preRestoreSchemaVersion: preRestoreVersion,
                restoredSchemaVersion: inspection.userVersion,
                integrityCheckResult: inspection.integrityCheck,
                status: const Value('COMPLETED'),
                reason: reason.trim(),
                restoredBy: actorUserId,
                createdAt: now,
              ),
            );

        await audit.logEvent(
          eventType: 'BACKUP_RESTORED',
          entityType: 'RESTORE',
          entityId: restoreId,
          actorUserId: actorUserId,
          actorRoleCode: 'SUPER_ADMIN',
          summary:
              'Restored database from ${backupFile.path} (schema v${inspection.userVersion}).',
          afterData: {
            'sourceFilePath': backupFile.path,
            'safetyBackupPath': safetyFile.path,
            'restoredSchemaVersion': inspection.userVersion,
          },
          reason: reason.trim(),
          createdAt: now,
        );
      });

      return RestoreHistoryView(
        id: restoreId,
        backupId: backupId,
        sourceFilePath: backupFile.path,
        safetyBackupPath: safetyFile.path,
        preRestoreSchemaVersion: preRestoreVersion,
        restoredSchemaVersion: inspection.userVersion,
        integrityCheckResult: inspection.integrityCheck,
        status: 'COMPLETED',
        reason: reason.trim(),
        restoredByName: actor.fullName,
        createdAt: now,
      );
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  }

  Future<List<BackupHistoryView>> listBackupHistory() async {
    final rows = await (_db.select(_db.backupHistory)
          ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
        .get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    return rows
        .map((b) => BackupHistoryView(
              id: b.id,
              backupCode: b.backupCode,
              backupType: b.backupType,
              filePath: b.filePath,
              fileSizeBytes: b.fileSizeBytes,
              sha256Checksum: b.sha256Checksum,
              encryptionAlgorithm: b.encryptionAlgorithm,
              kdfAlgorithm: b.kdfAlgorithm,
              schemaVersion: b.schemaVersion,
              status: b.status,
              verifiedAt: b.verifiedAt,
              notes: b.notes,
              createdByName: userMap[b.createdBy] ?? b.createdBy,
              createdAt: b.createdAt,
            ))
        .toList();
  }

  Future<List<RestoreHistoryView>> listRestoreHistory() async {
    final rows = await (_db.select(_db.restoreHistory)
          ..orderBy([(r) => OrderingTerm.desc(r.createdAt)]))
        .get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    return rows
        .map((r) => RestoreHistoryView(
              id: r.id,
              backupId: r.backupId,
              sourceFilePath: r.sourceFilePath,
              safetyBackupPath: r.safetyBackupPath,
              preRestoreSchemaVersion: r.preRestoreSchemaVersion,
              restoredSchemaVersion: r.restoredSchemaVersion,
              integrityCheckResult: r.integrityCheckResult,
              status: r.status,
              reason: r.reason,
              restoredByName: userMap[r.restoredBy] ?? r.restoredBy,
              createdAt: r.createdAt,
            ))
        .toList();
  }

  Future<ScheduledBackupConfigView?> getScheduledConfig() async {
    final row = await (_db.select(_db.scheduledBackupConfigs)
          ..limit(1))
        .getSingleOrNull();
    if (row == null) return null;
    return ScheduledBackupConfigView(
      id: row.id,
      configName: row.configName,
      frequency: row.frequency,
      timeOfDayIst: row.timeOfDayIst,
      destinationDir: row.destinationDir,
      retentionCount: row.retentionCount,
      isEnabled: row.isEnabled,
      lastRunAt: row.lastRunAt,
      nextRunAt: row.nextRunAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<void> saveScheduledConfig({
    required String actorUserId,
    required String frequency,
    required String timeOfDayIst,
    required String destinationDir,
    required int retentionCount,
    required bool isEnabled,
  }) async {
    await _requireActiveSuperAdmin(actorUserId);
    if (!const {'DAILY', 'WEEKLY'}.contains(frequency.toUpperCase())) {
      throw ArgumentError('Frequency must be DAILY or WEEKLY.');
    }
    if (retentionCount <= 0) {
      throw ArgumentError('Retention count must be positive.');
    }

    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.scheduledBackupConfigs)
            ..where((c) => c.configName.equals('DEFAULT_SCHEDULE')))
          .getSingleOrNull();

      final id = existing?.id ?? _uuid.v4();
      await _db.into(_db.scheduledBackupConfigs).insertOnConflictUpdate(
            ScheduledBackupConfigsCompanion.insert(
              id: id,
              configName: 'DEFAULT_SCHEDULE',
              frequency: frequency.toUpperCase(),
              timeOfDayIst: timeOfDayIst.trim(),
              destinationDir: destinationDir.trim(),
              retentionCount: Value(retentionCount),
              isEnabled: Value(isEnabled),
              updatedBy: Value(actorUserId),
              updatedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'SCHEDULED_BACKUP_UPDATED',
        entityType: 'SCHEDULED_BACKUP',
        entityId: id,
        actorUserId: actorUserId,
        actorRoleCode: 'SUPER_ADMIN',
        summary:
            'Updated scheduled backup config (${frequency.toUpperCase()} at $timeOfDayIst IST, enabled=$isEnabled).',
        createdAt: now,
      );
    });
  }
}
