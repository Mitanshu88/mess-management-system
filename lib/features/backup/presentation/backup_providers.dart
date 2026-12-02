import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/backup_repository.dart';
import '../data/scheduled_backup_runner.dart';
import '../domain/backup_models.dart';

final backupRepositoryProvider = FutureProvider<BackupRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return BackupRepository(db);
});

final backupHistoryProvider =
    FutureProvider<List<BackupHistoryView>>((ref) async {
  final repo = await ref.watch(backupRepositoryProvider.future);
  return repo.listBackupHistory();
});

final restoreHistoryProvider =
    FutureProvider<List<RestoreHistoryView>>((ref) async {
  final repo = await ref.watch(backupRepositoryProvider.future);
  return repo.listRestoreHistory();
});

final scheduledBackupConfigProvider =
    FutureProvider<ScheduledBackupConfigView?>((ref) async {
  final repo = await ref.watch(backupRepositoryProvider.future);
  return repo.getScheduledConfig();
});

final scheduledBackupRunnerProvider =
    FutureProvider<ScheduledBackupRunner>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final auth = ref.watch(authControllerProvider).value;
  final runner = ScheduledBackupRunner(db);
  if (auth?.isSuperAdmin == true && auth?.session != null) {
    runner.startPeriodic(superAdminUserId: auth!.session!.userId);
  }
  ref.onDispose(runner.dispose);
  return runner;
});
