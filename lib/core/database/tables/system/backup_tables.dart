import 'package:drift/drift.dart';

import '../staff_users.dart';

class SecurityKeyMetadata extends Table {
  TextColumn get id => text()();

  TextColumn get keyAlias => text()();

  TextColumn get algorithm => text()();

  IntColumn get keyVersion => integer()();

  TextColumn get keyFingerprintSha256 => text()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get rotatedAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SchemaMigrations extends Table {
  IntColumn get version => integer()();

  TextColumn get description => text()();

  TextColumn get checksum => text()();

  DateTimeColumn get appliedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {version};
}

class BackupHistory extends Table {
  TextColumn get id => text()();

  TextColumn get backupCode => text().unique()();

  TextColumn get backupType => text()(); // MANUAL | SCHEDULED | PRE_RESTORE_SAFETY

  TextColumn get filePath => text()();

  IntColumn get fileSizeBytes => integer()();

  TextColumn get sha256Checksum => text()();

  TextColumn get encryptionAlgorithm =>
      text().withDefault(const Constant('AES-256-GCM'))();

  TextColumn get kdfAlgorithm =>
      text().withDefault(const Constant('PBKDF2-HMAC-SHA256'))();

  IntColumn get schemaVersion => integer()();

  TextColumn get status =>
      text().withDefault(const Constant('COMPLETED'))(); // COMPLETED | VERIFIED | FAILED

  DateTimeColumn get verifiedAt => dateTime().nullable()();

  TextColumn get notes => text().nullable()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class RestoreHistory extends Table {
  TextColumn get id => text()();

  TextColumn get backupId =>
      text().nullable().references(BackupHistory, #id)();

  TextColumn get sourceFilePath => text()();

  TextColumn get safetyBackupPath => text()();

  IntColumn get preRestoreSchemaVersion => integer()();

  IntColumn get restoredSchemaVersion => integer()();

  TextColumn get integrityCheckResult => text()();

  TextColumn get status =>
      text().withDefault(const Constant('COMPLETED'))(); // COMPLETED | FAILED | ROLLED_BACK

  TextColumn get reason => text()();

  TextColumn get restoredBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ScheduledBackupConfigs extends Table {
  TextColumn get id => text()();

  TextColumn get configName => text().unique()();

  TextColumn get frequency => text()(); // DAILY | WEEKLY

  TextColumn get timeOfDayIst => text()(); // HH:mm

  TextColumn get destinationDir => text()();

  IntColumn get retentionCount =>
      integer().withDefault(const Constant(7))();

  BoolColumn get isEnabled =>
      boolean().withDefault(const Constant(false))();

  DateTimeColumn get lastRunAt => dateTime().nullable()();

  DateTimeColumn get nextRunAt => dateTime().nullable()();

  TextColumn get updatedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
