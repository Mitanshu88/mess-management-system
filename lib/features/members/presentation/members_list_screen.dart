import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../data/member_export_service.dart';
import '../domain/member_models.dart';
import 'member_form_dialog.dart';
import 'member_providers.dart';

class MembersListScreen extends ConsumerStatefulWidget {
  const MembersListScreen({super.key});

  @override
  ConsumerState<MembersListScreen> createState() => _MembersListScreenState();
}

class _MembersListScreenState extends ConsumerState<MembersListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;
  String? _selectedStatus;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  MemberSearchFilter get _filter => MemberSearchFilter(
        query: _query,
        categoryId: _selectedCategoryId,
        status: _selectedStatus,
      );

  Future<void> _openCreateDialog() async {
    final created = await showMemberFormDialog(context);
    if (created) {
      ref.invalidate(memberSearchResultsProvider);
    }
  }

  Future<void> _exportCsv(List<MemberListItem> items) async {
    final csvContent = MemberExportService.toCsv(items);
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File(
      '${dir.path}${Platform.pathSeparator}armess_members_$timestamp.csv',
    );
    await file.writeAsString(csvContent);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported ${items.length} members to ${file.path}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(memberCategoriesProvider);
    final membersAsync = ref.watch(memberSearchResultsProvider(_filter));
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.tablet;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Member Management',
            subtitle: 'Register, search, and manage mess members and QR IDs.',
            trailing: Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (membersAsync.value != null &&
                    membersAsync.value!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _exportCsv(membersAsync.value!),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Export CSV'),
                  ),
                FilledButton.icon(
                  onPressed: _openCreateDialog,
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Add Member'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          EnterpriseCard(
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: isDesktop ? 320 : double.infinity,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search name, MEM code, phone, or Official ID',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: categoriesAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (categories) => DropdownButtonFormField<String?>(
                      initialValue: _selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All Categories'),
                        ),
                        ...categories.map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setState(() => _selectedCategoryId = v),
                    ),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedStatus,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('All Statuses')),
                      DropdownMenuItem(value: 'ACTIVE', child: Text('Active')),
                      DropdownMenuItem(
                        value: 'INACTIVE',
                        child: Text('Inactive'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedStatus = v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: membersAsync.when(
              loading: () => const LoadingStateView(message: 'Loading members...'),
              error: (e, _) => ErrorStateView(
                message: e.toString(),
                onRetry: () => ref.invalidate(memberSearchResultsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyStateView(
                    title: 'No Members Found',
                    subtitle: _query.isNotEmpty
                        ? 'Try adjusting your search or filters.'
                        : 'Register your first member to get started.',
                    icon: Icons.people_outline,
                    action: FilledButton.icon(
                      onPressed: _openCreateDialog,
                      icon: const Icon(Icons.person_add_outlined),
                      label: const Text('Add Member'),
                    ),
                  );
                }

                if (isDesktop) {
                  return EnterpriseCard(
                    padding: EdgeInsets.zero,
                    child: SingleChildScrollView(
                      child: DataTable(
                        showCheckboxColumn: false,
                        columns: const [
                          DataColumn(label: Text('Code')),
                          DataColumn(label: Text('Full Name')),
                          DataColumn(label: Text('Category')),
                          DataColumn(label: Text('Primary Phone')),
                          DataColumn(label: Text('Joined')),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: items.map((m) {
                          return DataRow(
                            onSelectChanged: (_) =>
                                context.go('/members/${m.id}'),
                            cells: [
                              DataCell(
                                Text(
                                  m.memberCode,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              DataCell(Text(m.fullName)),
                              DataCell(Text(m.categoryName)),
                              DataCell(Text(m.primaryPhone ?? '—')),
                              DataCell(Text(m.joiningDate)),
                              DataCell(_StatusBadge(status: m.status)),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final m = items[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${m.memberCode} · ${m.fullName}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${m.categoryName}${m.primaryPhone != null ? ' · ${m.primaryPhone}' : ''}',
                        ),
                        trailing: _StatusBadge(status: m.status),
                        onTap: () => context.go('/members/${m.id}'),
                      ),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isActive = status == 'ACTIVE';
    final color = isActive ? AppTheme.successGreen : AppTheme.dangerRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
