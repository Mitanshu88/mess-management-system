import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../domain/admin_models.dart';
import 'administration_providers.dart';

class AdministrationScreen extends ConsumerStatefulWidget {
  const AdministrationScreen({super.key});

  @override
  ConsumerState<AdministrationScreen> createState() =>
      _AdministrationScreenState();
}

class _AdministrationScreenState extends ConsumerState<AdministrationScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(staffAccountsProvider);
    ref.invalidate(systemSettingsListProvider);
    ref.invalidate(approvalRulesProvider);
    ref.invalidate(approvalRequestsProvider);
    ref.invalidate(auditLogsListProvider);
    ref.invalidate(notificationsListProvider);
    ref.invalidate(applicationLogsListProvider);
    ref.invalidate(dataArchivesListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).value;
    final isSuperAdmin = auth?.isSuperAdmin ?? false;
    final currentUserId = auth?.session?.userId ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(
            tooltip: 'Refresh All',
            icon: const Icon(Icons.refresh),
            onPressed: _refreshAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Admin Accounts'),
            Tab(text: 'System Settings'),
            Tab(text: 'Maker-Checker Approvals'),
            Tab(text: 'Audit Logs'),
            Tab(text: 'Notifications & Logs'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _AdminAccountsTab(
            isSuperAdmin: isSuperAdmin,
            currentUserId: currentUserId,
            onRefresh: _refreshAll,
          ),
          _SystemSettingsTab(
            isSuperAdmin: isSuperAdmin,
            currentUserId: currentUserId,
            onRefresh: _refreshAll,
          ),
          _ApprovalsTab(
            isSuperAdmin: isSuperAdmin,
            currentUserId: currentUserId,
            onRefresh: _refreshAll,
          ),
          const _AuditLogsTab(),
          _InfraLogsTab(currentUserId: currentUserId),
        ],
      ),
    );
  }
}

class _AdminAccountsTab extends ConsumerWidget {
  const _AdminAccountsTab({
    required this.isSuperAdmin,
    required this.currentUserId,
    required this.onRefresh,
  });

  final bool isSuperAdmin;
  final String currentUserId;
  final VoidCallback onRefresh;

  Future<void> _showCreateAdminDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final loginCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Admin Account'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: loginCtrl,
                  decoration: const InputDecoration(labelText: 'Login ID *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Temporary Password *',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Mobile Number'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final repo =
                    await ref.read(administrationRepositoryProvider.future);
                await repo.createAdmin(
                  actorUserId: currentUserId,
                  loginId: loginCtrl.text,
                  fullName: nameCtrl.text,
                  temporaryPassword: passCtrl.text,
                  mobileNumber:
                      phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text,
                  email: emailCtrl.text.trim().isEmpty ? null : emailCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    loginCtrl.dispose();
    nameCtrl.dispose();
    passCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();

    if (created == true) {
      onRefresh();
    }
  }

  Future<void> _showResetPasswordDialog(
    BuildContext context,
    WidgetRef ref,
    StaffAdminView user,
  ) async {
    final passCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reset Password: ${user.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New Temporary Password *',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final repo =
                    await ref.read(administrationRepositoryProvider.future);
                await repo.resetAdminPassword(
                  actorUserId: currentUserId,
                  targetUserId: user.id,
                  temporaryPassword: passCtrl.text,
                  reason: reasonCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    passCtrl.dispose();
    reasonCtrl.dispose();
    if (ok == true) onRefresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncUsers = ref.watch(staffAccountsProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Administrator Accounts',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (isSuperAdmin)
                FilledButton.icon(
                  onPressed: () => _showCreateAdminDialog(context, ref),
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Create Admin'),
                )
              else
                const Chip(
                  label: Text('Read-only (Super Admin required to modify)'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncUsers.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (users) => ListView.separated(
                itemCount: users.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, idx) {
                  final u = users[idx];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        u.isSuperAdmin
                            ? Icons.verified_user_outlined
                            : Icons.person_outline,
                      ),
                    ),
                    title: Text('${u.fullName} (${u.loginId})'),
                    subtitle: Text(
                      '${u.roleName} • ${u.employeeCode} • Status: ${u.accountStatus}',
                    ),
                    trailing: isSuperAdmin && !u.isSuperAdmin
                        ? Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () =>
                                    _showResetPasswordDialog(context, ref, u),
                                child: const Text('Reset Password'),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  final repo = await ref.read(
                                      administrationRepositoryProvider.future);
                                  await repo.setAdminAccountStatus(
                                    actorUserId: currentUserId,
                                    targetUserId: u.id,
                                    status: u.isActive ? 'INACTIVE' : 'ACTIVE',
                                    reason: 'Admin status toggled by Super Admin',
                                  );
                                  onRefresh();
                                },
                                child: Text(
                                    u.isActive ? 'Deactivate' : 'Activate'),
                              ),
                            ],
                          )
                        : Chip(label: Text(u.roleCode)),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SystemSettingsTab extends ConsumerWidget {
  const _SystemSettingsTab({
    required this.isSuperAdmin,
    required this.currentUserId,
    required this.onRefresh,
  });

  final bool isSuperAdmin;
  final String currentUserId;
  final VoidCallback onRefresh;

  Future<void> _editSetting(
    BuildContext context,
    WidgetRef ref,
    SystemSettingView setting,
  ) async {
    final valCtrl = TextEditingController(text: setting.settingValue);
    final reasonCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update ${setting.settingKey}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (setting.description != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(setting.description!),
              ),
            TextField(
              controller: valCtrl,
              decoration: const InputDecoration(labelText: 'New Value *'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Change Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final repo =
                    await ref.read(administrationRepositoryProvider.future);
                await repo.updateSetting(
                  settingKey: setting.settingKey,
                  newValue: valCtrl.text,
                  updatedByUserId: currentUserId,
                  reason: reasonCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    valCtrl.dispose();
    reasonCtrl.dispose();
    if (ok == true) onRefresh();
  }

  Future<void> _showHistory(
    BuildContext context,
    WidgetRef ref,
    SystemSettingView setting,
  ) async {
    final repo = await ref.read(administrationRepositoryProvider.future);
    final versions = await repo.getSettingVersions(setting.id);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Version History: ${setting.settingKey}'),
        content: SizedBox(
          width: 460,
          height: 300,
          child: versions.isEmpty
              ? const Center(child: Text('No previous revisions recorded.'))
              : ListView.builder(
                  itemCount: versions.length,
                  itemBuilder: (_, i) {
                    final v = versions[i];
                    return ListTile(
                      title: Text(
                        'v${v.version}: ${v.previousValue ?? '-'} → ${v.newValue}',
                      ),
                      subtitle: Text(
                        'By ${v.changedByName ?? 'System'} • ${v.changedAt.toLocal()}'
                        '${v.reason != null && v.reason!.isNotEmpty ? '\nReason: ${v.reason}' : ''}',
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSettings = ref.watch(systemSettingsListProvider);
    return asyncSettings.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (settings) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: settings.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, idx) {
          final s = settings[idx];
          return ListTile(
            title: Text('${s.settingKey} = ${s.settingValue}'),
            subtitle: Text(
              '${s.category} • v${s.version} (${s.valueType})${s.description != null ? '\n${s.description}' : ''}',
            ),
            isThreeLine: s.description != null,
            trailing: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => _showHistory(context, ref, s),
                  child: const Text('History'),
                ),
                if (isSuperAdmin)
                  OutlinedButton(
                    onPressed: () => _editSetting(context, ref, s),
                    child: const Text('Edit'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ApprovalsTab extends ConsumerStatefulWidget {
  const _ApprovalsTab({
    required this.isSuperAdmin,
    required this.currentUserId,
    required this.onRefresh,
  });

  final bool isSuperAdmin;
  final String currentUserId;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_ApprovalsTab> createState() => _ApprovalsTabState();
}

class _ApprovalsTabState extends ConsumerState<_ApprovalsTab> {
  String _statusFilter = 'PENDING';

  Future<void> _decide(
    ApprovalRequestView req,
    String decision,
  ) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$decision: ${req.actionType}'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Decision Reason *'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final repo =
                    await ref.read(administrationRepositoryProvider.future);
                await repo.decideApprovalRequest(
                  requestId: req.id,
                  decision: decision,
                  decidedByUserId: widget.currentUserId,
                  reason: reasonCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: Text(decision),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
    if (ok == true) widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final filter = _statusFilter == 'ALL' ? null : _statusFilter;
    final requestsAsync = ref.watch(approvalRequestsProvider(filter));
    final rulesAsync = ref.watch(approvalRulesProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Maker-Checker Approval Requests',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            DropdownButton<String>(
              value: _statusFilter,
              items: const [
                DropdownMenuItem(value: 'PENDING', child: Text('Pending')),
                DropdownMenuItem(value: 'APPROVED', child: Text('Approved')),
                DropdownMenuItem(value: 'REJECTED', child: Text('Rejected')),
                DropdownMenuItem(value: 'ALL', child: Text('All')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _statusFilter = v);
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        requestsAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (reqs) => reqs.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No approval requests for this filter.'),
                )
              : Column(
                  children: reqs
                      .map((r) => Card(
                            child: ListTile(
                              title: Text('${r.actionType} (${r.status})'),
                              subtitle: Text(
                                'Source: ${r.sourceType} / ${r.sourceId}\n'
                                'Requested by ${r.requestedByName} • Reason: ${r.requestReason}'
                                '${r.decidedByName != null ? '\nDecided by ${r.decidedByName}: ${r.decisionReason ?? ''}' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: r.isPending &&
                                      r.requestedBy != widget.currentUserId
                                  ? Wrap(
                                      spacing: 8,
                                      children: [
                                        FilledButton.tonal(
                                          onPressed: () =>
                                              _decide(r, 'APPROVED'),
                                          child: const Text('Approve'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () =>
                                              _decide(r, 'REJECTED'),
                                          child: const Text('Reject'),
                                        ),
                                      ],
                                    )
                                  : Chip(label: Text(r.status)),
                            ),
                          ))
                      .toList(),
                ),
        ),
        const Divider(height: 32),
        Text(
          'Approval Rules',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        rulesAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (rules) => Column(
            children: rules
                .map((rule) => SwitchListTile(
                      title: Text(rule.actionType),
                      subtitle: Text(
                        rule.requiresSuperAdmin
                            ? 'Requires Super Admin approval'
                            : 'Admin or Super Admin approval',
                      ),
                      value: rule.isActive,
                      onChanged: widget.isSuperAdmin
                          ? (val) async {
                              final repo = await ref.read(
                                  administrationRepositoryProvider.future);
                              await repo.updateApprovalRule(
                                ruleId: rule.id,
                                requiresSuperAdmin: rule.requiresSuperAdmin,
                                thresholdPaise: rule.thresholdPaise,
                                isActive: val,
                                actorUserId: widget.currentUserId,
                              );
                              widget.onRefresh();
                            }
                          : null,
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _AuditLogsTab extends ConsumerStatefulWidget {
  const _AuditLogsTab();

  @override
  ConsumerState<_AuditLogsTab> createState() => _AuditLogsTabState();
}

class _AuditLogsTabState extends ConsumerState<_AuditLogsTab> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = (
      eventType: null,
      entityType: null,
      search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
    );
    final asyncLogs = ref.watch(auditLogsListProvider(filter));

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Search audit logs (event, entity, summary)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => setState(() {}),
                child: const Text('Search'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncLogs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (logs) {
                if (logs.isEmpty) {
                  return const Center(child: Text('No audit logs found.'));
                }
                return ListView.separated(
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final l = logs[idx];
                    return ListTile(
                      leading: Chip(label: Text(l.eventType)),
                      title: Text(l.summary),
                      subtitle: Text(
                        '${l.entityType}:${l.entityId} • Actor: ${l.actorName ?? 'System'} (${l.actorRoleCode ?? '-'}) • ${l.createdAt.toLocal()}'
                        '${l.reason != null && l.reason!.isNotEmpty ? '\nReason: ${l.reason}' : ''}',
                      ),
                      isThreeLine: true,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InfraLogsTab extends ConsumerStatefulWidget {
  const _InfraLogsTab({required this.currentUserId});
  final String currentUserId;

  @override
  ConsumerState<_InfraLogsTab> createState() => _InfraLogsTabState();
}

class _InfraLogsTabState extends ConsumerState<_InfraLogsTab> {
  String? _levelFilter;

  @override
  Widget build(BuildContext context) {
    final notifAsync = ref.watch(notificationsListProvider);
    final appLogsAsync = ref.watch(applicationLogsListProvider(_levelFilter));
    final archivesAsync = ref.watch(dataArchivesListProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Notifications', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        notifAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (items) => items.isEmpty
              ? const Text('No notifications.')
              : Column(
                  children: items
                      .map((n) => ListTile(
                            leading: Icon(
                              n.isRead
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                            ),
                            title: Text(n.title),
                            subtitle: Text('${n.message}\n${n.createdAt.toLocal()}'),
                            trailing: n.isRead
                                ? const Text('Read')
                                : TextButton(
                                    onPressed: () async {
                                      final repo = await ref.read(
                                          administrationRepositoryProvider
                                              .future);
                                      await repo.markNotificationRead(
                                        notificationId: n.id,
                                        userId: widget.currentUserId,
                                      );
                                      ref.invalidate(notificationsListProvider);
                                    },
                                    child: const Text('Mark Read'),
                                  ),
                          ))
                      .toList(),
                ),
        ),
        const Divider(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Application Logs',
                style: Theme.of(context).textTheme.titleMedium),
            DropdownButton<String?>(
              value: _levelFilter,
              hint: const Text('All Levels'),
              items: const [
                DropdownMenuItem(value: null, child: Text('All Levels')),
                DropdownMenuItem(value: 'INFO', child: Text('INFO')),
                DropdownMenuItem(value: 'WARN', child: Text('WARN')),
                DropdownMenuItem(value: 'ERROR', child: Text('ERROR')),
                DropdownMenuItem(value: 'FATAL', child: Text('FATAL')),
              ],
              onChanged: (v) => setState(() => _levelFilter = v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        appLogsAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (logs) => logs.isEmpty
              ? const Text('No application logs recorded.')
              : Column(
                  children: logs
                      .map((l) => ListTile(
                            leading: Chip(label: Text(l.level)),
                            title: Text('[${l.module}] ${l.message}'),
                            subtitle: Text('${l.createdAt.toLocal()}'),
                          ))
                      .toList(),
                ),
        ),
        const Divider(height: 32),
        Text('Data Archives', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        archivesAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (archives) => archives.isEmpty
              ? const Text('No data archives recorded.')
              : Column(
                  children: archives
                      .map((a) => ListTile(
                            title: Text('${a.archiveType} (${a.periodRange})'),
                            subtitle: Text(
                              'By ${a.archivedByName} • ${a.archivedAt.toLocal()}\n${a.filePath}',
                            ),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }
}
