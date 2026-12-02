class BackupHistoryView {
  const BackupHistoryView({
    required this.id,
    required this.backupCode,
    required this.backupType,
    required this.filePath,
    required this.fileSizeBytes,
    required this.sha256Checksum,
    required this.encryptionAlgorithm,
    required this.kdfAlgorithm,
    required this.schemaVersion,
    required this.status,
    this.verifiedAt,
    this.notes,
    required this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String backupCode;
  final String backupType;
  final String filePath;
  final int fileSizeBytes;
  final String sha256Checksum;
  final String encryptionAlgorithm;
  final String kdfAlgorithm;
  final int schemaVersion;
  final String status;
  final DateTime? verifiedAt;
  final String? notes;
  final String createdByName;
  final DateTime createdAt;
}

class RestoreHistoryView {
  const RestoreHistoryView({
    required this.id,
    this.backupId,
    required this.sourceFilePath,
    required this.safetyBackupPath,
    required this.preRestoreSchemaVersion,
    required this.restoredSchemaVersion,
    required this.integrityCheckResult,
    required this.status,
    required this.reason,
    required this.restoredByName,
    required this.createdAt,
  });

  final String id;
  final String? backupId;
  final String sourceFilePath;
  final String safetyBackupPath;
  final int preRestoreSchemaVersion;
  final int restoredSchemaVersion;
  final String integrityCheckResult;
  final String status;
  final String reason;
  final String restoredByName;
  final DateTime createdAt;
}

class ScheduledBackupConfigView {
  const ScheduledBackupConfigView({
    required this.id,
    required this.configName,
    required this.frequency,
    required this.timeOfDayIst,
    required this.destinationDir,
    required this.retentionCount,
    required this.isEnabled,
    this.lastRunAt,
    this.nextRunAt,
    required this.updatedAt,
  });

  final String id;
  final String configName;
  final String frequency;
  final String timeOfDayIst;
  final String destinationDir;
  final int retentionCount;
  final bool isEnabled;
  final DateTime? lastRunAt;
  final DateTime? nextRunAt;
  final DateTime updatedAt;
}

class BackupVerificationResult {
  const BackupVerificationResult({
    required this.isValid,
    required this.schemaVersion,
    required this.integrityCheck,
    required this.sha256Checksum,
  });

  final bool isValid;
  final int schemaVersion;
  final String integrityCheck;
  final String sha256Checksum;
}
