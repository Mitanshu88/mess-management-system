import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/database/database_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/backup_models.dart';
import 'backup_providers.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(backupHistoryProvider);
    ref.invalidate(restoreHistoryProvider);
    ref.invalidate(scheduledBackupConfigProvider);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).value;
    if (!(auth?.isSuperAdmin ?? false)) {
      return const Scaffold(
        body: Center(
          child: Text('Access Denied: Super Admin privileges required.'),
        ),
      );
    }

    final userId = auth!.session!.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore (AES-256-GCM)'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _refreshAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Create & Verify'),
            Tab(text: 'Restore Database'),
            Tab(text: 'Scheduled Backups'),
            Tab(text: 'Restore History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _CreateVerifyTab(userId: userId, onRefresh: _refreshAll),
          _RestoreTab(userId: userId, onRefresh: _refreshAll),
          _ScheduleTab(userId: userId, onRefresh: _refreshAll),
          const _RestoreHistoryTab(),
        ],
      ),
    );
  }
}

class _CreateVerifyTab extends ConsumerStatefulWidget {
  const _CreateVerifyTab({required this.userId, required this.onRefresh});

  final String userId;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_CreateVerifyTab> createState() => _CreateVerifyTabState();
}

class _CreateVerifyTabState extends ConsumerState<_CreateVerifyTab> {
  final _passCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _passCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _createBackup() async {
    setState(() => _busy = true);
    try {
      final repo = await ref.read(backupRepositoryProvider.future);
      final docsDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory(
        '${docsDir.path}${Platform.pathSeparator}armess_backups',
      );
      final res = await repo.createBackup(
        actorUserId: widget.userId,
        passphrase: _passCtrl.text,
        destinationDir: backupDir,
        notes: _notesCtrl.text,
      );
      _passCtrl.clear();
      _notesCtrl.clear();
      widget.onRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup ${res.backupCode} created.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyBackup(BackupHistoryView item) async {
    final passCtrl = TextEditingController();
    final pass = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Verify ${item.backupCode}'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Backup Passphrase *'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, passCtrl.text),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    passCtrl.dispose();
    if (pass == null || pass.isEmpty) return;

    try {
      final repo = await ref.read(backupRepositoryProvider.future);
      final res = await repo.verifyBackup(
        actorUserId: widget.userId,
        backupFile: File(item.filePath),
        passphrase: pass,
        backupId: item.id,
      );
      widget.onRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.isValid
                  ? 'Verified OK (schema v${res.schemaVersion}, integrity=${res.integrityCheck})'
                  : 'Verification FAILED (${res.integrityCheck})',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verification failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncBackups = ref.watch(backupHistoryProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Encrypted Offline Backup',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Encryption Passphrase (min 8 chars) *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _createBackup,
                  icon: const Icon(Icons.lock_outline),
                  label: Text(_busy ? 'Encrypting...' : 'Create Backup'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Backup History',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        asyncBackups.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (items) => items.isEmpty
              ? const Text('No backups created yet.')
              : Column(
                  children: items
                      .map((b) => Card(
                            child: ListTile(
                              leading: Chip(label: Text(b.status)),
                              title: Text(
                                '${b.backupCode} (${b.backupType}) • v${b.schemaVersion}',
                              ),
                              subtitle: Text(
                                '${b.filePath}\n'
                                'Size: ${(b.fileSizeBytes / 1024).toStringAsFixed(1)} KB • SHA-256: ${b.sha256Checksum.substring(0, 12)}...',
                              ),
                              isThreeLine: true,
                              trailing: OutlinedButton(
                                onPressed: () => _verifyBackup(b),
                                child: const Text('Verify'),
                              ),
                            ),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}

class _RestoreTab extends ConsumerStatefulWidget {
  const _RestoreTab({required this.userId, required this.onRefresh});

  final String userId;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_RestoreTab> createState() => _RestoreTabState();
}

class _RestoreTabState extends ConsumerState<_RestoreTab> {
  final _pathCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  String? _selectedBackupId;
  bool _busy = false;

  @override
  void dispose() {
    _pathCtrl.dispose();
    _passCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Database Restore'),
        content: const Text(
          'Restoring will replace the active database after creating a pre-restore safety backup. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final repo = await ref.read(backupRepositoryProvider.future);
      final docsDir = await getApplicationDocumentsDirectory();
      final activeDbFile = File(
        '${docsDir.path}${Platform.pathSeparator}armess_database.sqlite',
      );
      final safetyDir = Directory(
        '${docsDir.path}${Platform.pathSeparator}armess_safety_backups',
      );

      await repo.restoreBackup(
        actorUserId: widget.userId,
        backupFile: File(_pathCtrl.text.trim()),
        passphrase: _passCtrl.text,
        reason: _reasonCtrl.text,
        activeDbFile: activeDbFile,
        safetyDir: safetyDir,
        backupId: _selectedBackupId,
        closeActiveDb: () async {
          final db = await ref.read(databaseProvider.future);
          await db.close();
        },
        reopenDb: () async {
          ref.invalidate(databaseProvider);
          return ref.read(databaseProvider.future);
        },
      );

      _passCtrl.clear();
      _reasonCtrl.clear();
      widget.onRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database restored successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final backupsAsync = ref.watch(backupHistoryProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (backupsAsync.hasValue && backupsAsync.value!.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            initialValue: _selectedBackupId,
            decoration: const InputDecoration(
              labelText: 'Select from Backup History (optional)',
              border: OutlineInputBorder(),
            ),
            items: backupsAsync.value!
                .map((b) => DropdownMenuItem(
                      value: b.id,
                      child: Text('${b.backupCode} (${b.status})'),
                    ))
                .toList(),
            onChanged: (id) {
              setState(() {
                _selectedBackupId = id;
                final match =
                    backupsAsync.value!.where((b) => b.id == id).firstOrNull;
                if (match != null) {
                  _pathCtrl.text = match.filePath;
                }
              });
            },
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _pathCtrl,
          decoration: const InputDecoration(
            labelText: 'Backup File Path (.armessbak) *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Backup Passphrase *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Mandatory Restore Reason *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _restore,
          icon: const Icon(Icons.restore),
          label: Text(_busy ? 'Restoring...' : 'Verify & Restore Database'),
        ),
      ],
    );
  }
}

class _ScheduleTab extends ConsumerStatefulWidget {
  const _ScheduleTab({required this.userId, required this.onRefresh});

  final String userId;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends ConsumerState<_ScheduleTab> {
  String _frequency = 'DAILY';
  final _timeCtrl = TextEditingController(text: '23:00');
  final _dirCtrl = TextEditingController();
  final _retentionCtrl = TextEditingController(text: '7');
  final _passCtrl = TextEditingController();
  bool _enabled = false;
  bool _initialized = false;

  @override
  void dispose() {
    _timeCtrl.dispose();
    _dirCtrl.dispose();
    _retentionCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncCfg = ref.watch(scheduledBackupConfigProvider);
    return asyncCfg.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (cfg) {
        if (!_initialized && cfg != null) {
          _frequency = cfg.frequency;
          _timeCtrl.text = cfg.timeOfDayIst;
          _dirCtrl.text = cfg.destinationDir;
          _retentionCtrl.text = '${cfg.retentionCount}';
          _enabled = cfg.isEnabled;
          _initialized = true;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _frequency,
              decoration: const InputDecoration(
                labelText: 'Frequency',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'DAILY', child: Text('Daily')),
                DropdownMenuItem(value: 'WEEKLY', child: Text('Weekly')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _frequency = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _timeCtrl,
              decoration: const InputDecoration(
                labelText: 'Time of Day (IST, HH:mm)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _dirCtrl,
              decoration: const InputDecoration(
                labelText: 'Destination Directory',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _retentionCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Retention Count',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Enable Scheduled Backups'),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Scheduled Passphrase (stored in SecureStorage, optional update)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                try {
                  final repo =
                      await ref.read(backupRepositoryProvider.future);
                  await repo.saveScheduledConfig(
                    actorUserId: widget.userId,
                    frequency: _frequency,
                    timeOfDayIst: _timeCtrl.text,
                    destinationDir: _dirCtrl.text,
                    retentionCount: int.tryParse(_retentionCtrl.text) ?? 7,
                    isEnabled: _enabled,
                  );
                  if (_passCtrl.text.trim().isNotEmpty) {
                    final runner =
                        await ref.read(scheduledBackupRunnerProvider.future);
                    await runner.saveScheduledPassphrase(_passCtrl.text);
                    _passCtrl.clear();
                  }
                  widget.onRefresh();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Scheduled backup configuration saved.'),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: const Text('Save Schedule'),
            ),
          ],
        );
      },
    );
  }
}

class _RestoreHistoryTab extends ConsumerWidget {
  const _RestoreHistoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncRestores = ref.watch(restoreHistoryProvider);
    return asyncRestores.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return const Center(child: Text('No restore operations recorded.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, idx) {
            final r = items[idx];
            return ListTile(
              leading: Chip(label: Text(r.status)),
              title: Text(
                'Restored by ${r.restoredByName} (v${r.preRestoreSchemaVersion} → v${r.restoredSchemaVersion})',
              ),
              subtitle: Text(
                'Reason: ${r.reason}\nSafety Backup: ${r.safetyBackupPath}\n${r.createdAt.toLocal()}',
              ),
              isThreeLine: true,
            );
          },
        );
      },
    );
  }
}
