import 'dart:io';

import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/backup/data/backup_crypto_service.dart';
import 'package:armess_app/features/backup/data/backup_repository.dart';
import 'package:armess_app/features/backup/data/scheduled_backup_runner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryKeyStore implements KeyMaterialStore {
  final Map<String, String> _store = {};

  @override
  Future<String?> readKey(String keyName) async => _store[keyName];

  @override
  Future<void> writeKey(String keyName, String base64Value) async {
    _store[keyName] = base64Value;
  }
}

void main() {
  late Directory tempDir;
  late File activeDbFile;
  late Directory backupDir;
  late Directory safetyDir;
  late AppDatabase db;
  late String superAdminId;
  late String adminId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('armess_backup_test_');
    activeDbFile = File('${tempDir.path}${Platform.pathSeparator}armess.sqlite');
    backupDir = Directory('${tempDir.path}${Platform.pathSeparator}backups');
    safetyDir = Directory('${tempDir.path}${Platform.pathSeparator}safety');

    db = AppDatabase(executor: NativeDatabase(activeDbFile));
    await DatabaseSeeder.seedInitialData(db);

    final authRepo = AuthRepository(db);
    await authRepo.createInitialSuperAdmin(
      loginId: 'superadmin',
      fullName: 'Super Admin',
      password: 'Password@123',
    );
    final users = await db.select(db.staffUsers).get();
    superAdminId = users.first.id;

    adminId = await authRepo.createAdmin(
      createdByUserId: superAdminId,
      loginId: 'opsadmin',
      fullName: 'Ops Admin',
      password: 'TempPass@123',
    );
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Super Admin creates & verifies encrypted backup; wrong passphrase fails; Admin blocked',
      () async {
    final repo = BackupRepository(
      db,
      cryptoService: BackupCryptoService(pbkdf2Iterations: 1000),
    );

    // Regular Admin must be blocked
    await expectLater(
      () => repo.createBackup(
        actorUserId: adminId,
        passphrase: 'StrongPassphrase#1',
        destinationDir: backupDir,
      ),
      throwsStateError,
    );

    final backup = await repo.createBackup(
      actorUserId: superAdminId,
      passphrase: 'StrongPassphrase#1',
      destinationDir: backupDir,
      notes: 'Pre-upgrade snapshot',
    );
    expect(backup.backupCode, 'BAK000001');
    expect(File(backup.filePath).existsSync(), isTrue);

    // Wrong passphrase must fail AES-256-GCM auth tag verification
    await expectLater(
      () => repo.verifyBackup(
        actorUserId: superAdminId,
        backupFile: File(backup.filePath),
        passphrase: 'WrongPassphrase#99',
        backupId: backup.id,
      ),
      throwsA(isA<Exception>()),
    );

    final verified = await repo.verifyBackup(
      actorUserId: superAdminId,
      backupFile: File(backup.filePath),
      passphrase: 'StrongPassphrase#1',
      backupId: backup.id,
    );
    expect(verified.isValid, isTrue);
    expect(verified.integrityCheck, 'ok');
    expect(verified.schemaVersion, 15);

    final history = await repo.listBackupHistory();
    expect(history.first.status, 'VERIFIED');
  });

  test('Full restore creates safety backup, swaps DB, and logs restore_history',
      () async {
    final fastCrypto = BackupCryptoService(pbkdf2Iterations: 1000);
    final repo = BackupRepository(db, cryptoService: fastCrypto);

    final backup = await repo.createBackup(
      actorUserId: superAdminId,
      passphrase: 'RestorePass#2026',
      destinationDir: backupDir,
    );

    // Mutate DB after backup: add a custom department
    await db.into(db.departments).insert(
          DepartmentsCompanion.insert(
            id: 'extra-dept-id',
            departmentCode: 'TEMP_MUTATION',
            departmentName: 'Temporary Mutation',
          ),
        );
    final beforeDepts = await db.select(db.departments).get();
    expect(beforeDepts.length, 6);

    final restoreView = await repo.restoreBackup(
      actorUserId: superAdminId,
      backupFile: File(backup.filePath),
      passphrase: 'RestorePass#2026',
      reason: 'Rollback test mutation',
      activeDbFile: activeDbFile,
      safetyDir: safetyDir,
      backupId: backup.id,
      closeActiveDb: () => db.close(),
      reopenDb: () async {
        db = AppDatabase(executor: NativeDatabase(activeDbFile));
        return db;
      },
    );

    expect(restoreView.status, 'COMPLETED');
    expect(restoreView.integrityCheckResult, 'ok');
    expect(File(restoreView.safetyBackupPath).existsSync(), isTrue);

    // Restored DB should have original 5 departments, not 6
    final restoredDepts = await db.select(db.departments).get();
    expect(restoredDepts.length, 5);

    final restoreHist = await BackupRepository(db).listRestoreHistory();
    expect(restoreHist.length, 1);
    expect(restoreHist.first.reason, 'Rollback test mutation');
  });

  test('Scheduled backup config saves and loads for Super Admin', () async {
    final repo = BackupRepository(db);
    await repo.saveScheduledConfig(
      actorUserId: superAdminId,
      frequency: 'DAILY',
      timeOfDayIst: '23:30',
      destinationDir: backupDir.path,
      retentionCount: 14,
      isEnabled: true,
    );

    final cfg = await repo.getScheduledConfig();
    expect(cfg, isNotNull);
    expect(cfg!.frequency, 'DAILY');
    expect(cfg.retentionCount, 14);
    expect(cfg.isEnabled, isTrue);
  });

  test('ScheduledBackupRunner runs when due and skips duplicate run same day',
      () async {
    final fastRepo = BackupRepository(
      db,
      cryptoService: BackupCryptoService(pbkdf2Iterations: 1000),
    );
    final runner = ScheduledBackupRunner(
      db,
      backupRepository: fastRepo,
      keyStore: _InMemoryKeyStore(),
    );

    await fastRepo.saveScheduledConfig(
      actorUserId: superAdminId,
      frequency: 'DAILY',
      timeOfDayIst: '08:00',
      destinationDir: backupDir.path,
      retentionCount: 2,
      isEnabled: true,
    );
    await runner.saveScheduledPassphrase('SchedPass#2026');

    // 09:00 IST (03:30 UTC) is past 08:00 IST -> should run
    final run1 = await runner.runIfDue(
      actorUserId: superAdminId,
      nowUtc: DateTime.utc(2026, 12, 1, 3, 30),
    );
    expect(run1, isNotNull);
    expect(run1!.backupType, 'SCHEDULED');

    // 10:00 IST same day -> should skip
    final run2 = await runner.runIfDue(
      actorUserId: superAdminId,
      nowUtc: DateTime.utc(2026, 12, 1, 4, 30),
    );
    expect(run2, isNull);
  });
}
