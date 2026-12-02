import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/crypto_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../domain/backup_models.dart';
import 'backup_repository.dart';

/// Executes scheduled offline encrypted backups and enforces retention count.
class ScheduledBackupRunner {
  ScheduledBackupRunner(
    this._db, {
    BackupRepository? backupRepository,
    KeyMaterialStore? keyStore,
  })  : _repo = backupRepository ?? BackupRepository(_db),
        _keyStore = keyStore ?? SecureStorageKeyMaterialStore();

  final AppDatabase _db;
  final BackupRepository _repo;
  final KeyMaterialStore _keyStore;

  static const String _passphraseKey =
      'armess_scheduled_backup_passphrase_v1';

  Timer? _timer;
  bool _running = false;

  Future<void> saveScheduledPassphrase(String passphrase) async {
    if (passphrase.trim().length < 8) {
      throw ArgumentError(
        'Scheduled backup passphrase must be at least 8 characters.',
      );
    }
    await _keyStore.writeKey(_passphraseKey, passphrase);
  }

  Future<bool> hasScheduledPassphrase() async {
    final val = await _keyStore.readKey(_passphraseKey);
    return val != null && val.trim().length >= 8;
  }

  void startPeriodic({required String superAdminUserId}) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      runIfDue(actorUserId: superAdminUserId);
    });
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }

  /// Checks if the configured schedule is due at [nowUtc] and executes backup.
  Future<BackupHistoryView?> runIfDue({
    required String actorUserId,
    DateTime? nowUtc,
  }) async {
    if (_running) return null;
    _running = true;

    try {
      final cfg = await (_db.select(_db.scheduledBackupConfigs)
            ..where((c) => c.configName.equals('DEFAULT_SCHEDULE')))
          .getSingleOrNull();
      if (cfg == null || !cfg.isEnabled || cfg.destinationDir.trim().isEmpty) {
        return null;
      }

      final passphrase = await _keyStore.readKey(_passphraseKey);
      if (passphrase == null || passphrase.trim().length < 8) {
        return null;
      }

      final utc = (nowUtc ?? DateTime.now()).toUtc();
      final ist = utc.add(DateUtilities.istOffset);

      final parts = cfg.timeOfDayIst.split(':');
      if (parts.length != 2) return null;
      final targetHour = int.tryParse(parts[0]) ?? 23;
      final targetMin = int.tryParse(parts[1]) ?? 0;

      final scheduledIstToday =
          DateTime(ist.year, ist.month, ist.day, targetHour, targetMin);
      if (ist.isBefore(scheduledIstToday)) {
        return null;
      }

      if (cfg.lastRunAt != null) {
        final lastIst = cfg.lastRunAt!.toUtc().add(DateUtilities.istOffset);
        if (cfg.frequency == 'DAILY' &&
            lastIst.year == ist.year &&
            lastIst.month == ist.month &&
            lastIst.day == ist.day) {
          return null;
        }
        if (cfg.frequency == 'WEEKLY' &&
            ist.difference(lastIst).inDays < 7) {
          return null;
        }
      }

      final result = await _repo.createBackup(
        actorUserId: actorUserId,
        passphrase: passphrase,
        destinationDir: Directory(cfg.destinationDir),
        backupType: 'SCHEDULED',
        notes: 'Automated ${cfg.frequency} backup',
      );

      final nextRunIst = cfg.frequency == 'WEEKLY'
          ? scheduledIstToday.add(const Duration(days: 7))
          : scheduledIstToday.add(const Duration(days: 1));

      await (_db.update(_db.scheduledBackupConfigs)
            ..where((c) => c.id.equals(cfg.id)))
          .write(
        ScheduledBackupConfigsCompanion(
          lastRunAt: Value(utc),
          nextRunAt: Value(nextRunIst.subtract(DateUtilities.istOffset)),
          updatedAt: Value(utc),
        ),
      );

      await _pruneOldScheduledFiles(cfg.retentionCount);
      return result;
    } finally {
      _running = false;
    }
  }

  Future<void> _pruneOldScheduledFiles(int retentionCount) async {
    if (retentionCount <= 0) return;
    final scheduled = await (_db.select(_db.backupHistory)
          ..where((b) => b.backupType.equals('SCHEDULED'))
          ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
        .get();

    if (scheduled.length <= retentionCount) return;

    for (final old in scheduled.skip(retentionCount)) {
      final f = File(old.filePath);
      if (f.existsSync()) {
        await f.delete();
      }
    }
  }
}
