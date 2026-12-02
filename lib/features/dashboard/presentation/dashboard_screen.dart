import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../reports/presentation/reports_providers.dart';

String _fmtPaise(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).value;
    final session = auth?.session;
    final isSuperAdmin = auth?.isSuperAdmin ?? false;
    final dashAsync = ref.watch(operationalDashboardProvider);

    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1200
        ? 4
        : width >= AppBreakpoints.tablet
            ? 2
            : 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: SectionHeader(
                  title: 'Operational Overview',
                  subtitle:
                      'Signed in as ${session?.fullName ?? ''} (${session?.roleCode ?? ''})',
                ),
              ),
              IconButton(
                tooltip: 'Refresh Dashboard',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(operationalDashboardProvider),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          dashAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text('Unable to load live metrics: $err'),
              ),
            ),
            data: (d) => GridView(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                mainAxisExtent: 172,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                MetricSummaryCard(
                  title: 'Active Members',
                  value: '${d.activeMembers}',
                  subtitle: '${d.inactiveMembers} inactive members',
                  icon: Icons.people_outline,
                  onTap: () => context.go('/members'),
                ),
                MetricSummaryCard(
                  title: "Today's Meals",
                  value: '${d.todayMemberAttendance + d.todayGuestAttendance}',
                  subtitle:
                      '${d.todayMemberAttendance} members • ${d.todayGuestAttendance} guests',
                  icon: Icons.qr_code_scanner_outlined,
                  accentColor: AppTheme.secondaryTeal,
                  onTap: () => context.go('/attendance'),
                ),
                MetricSummaryCard(
                  title: 'Active Guest Visits',
                  value: '${d.activeGuestVisits}',
                  subtitle: 'Permanent & temporary guests',
                  icon: Icons.person_add_alt_1_outlined,
                  onTap: () => context.go('/guests'),
                ),
                MetricSummaryCard(
                  title: 'Low Stock Alerts',
                  value: '${d.lowStockAlertCount}',
                  subtitle: 'Inventory & FIFO batches',
                  icon: Icons.inventory_2_outlined,
                  accentColor: d.lowStockAlertCount > 0
                      ? AppTheme.warningAmber
                      : AppTheme.successGreen,
                  onTap: () => context.go('/inventory'),
                ),
                MetricSummaryCard(
                  title: 'Today Bar Sales',
                  value: _fmtPaise(d.todayBarSalesPaise),
                  subtitle: 'Completed transactions today',
                  icon: Icons.local_bar_outlined,
                  onTap: () => context.go('/bar'),
                ),
                MetricSummaryCard(
                  title: 'Monthly Billed',
                  value: _fmtPaise(d.monthlyBilledPaise),
                  subtitle: 'Collected: ${_fmtPaise(d.monthlyCollectedPaise)}',
                  icon: Icons.receipt_long_outlined,
                  accentColor: AppTheme.successGreen,
                  onTap: () => context.go('/billing'),
                ),
                MetricSummaryCard(
                  title: 'Receivables',
                  value: _fmtPaise(d.outstandingReceivablesPaise),
                  subtitle: 'Payables: ${_fmtPaise(d.supplierPayablesPaise)}',
                  icon: Icons.account_balance_outlined,
                  onTap: () => context.go('/finance'),
                ),
                MetricSummaryCard(
                  title: 'Pending Approvals',
                  value: '${d.pendingApprovalsCount}',
                  subtitle: 'Period ${d.currentPeriodMonth} (${d.currentPeriodStatus})',
                  icon: Icons.admin_panel_settings_outlined,
                  accentColor: d.pendingApprovalsCount > 0
                      ? AppTheme.warningAmber
                      : AppTheme.secondaryTeal,
                  onTap: () => context.go('/administration'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Quick Actions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => context.go('/attendance'),
                icon: const Icon(Icons.qr_code_scanner_outlined, size: 18),
                label: const Text('Scan Attendance'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => context.go('/payments'),
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('Record Payment'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => context.go('/reports'),
                icon: const Icon(Icons.analytics_outlined, size: 18),
                label: const Text('Reports & Exports'),
              ),
              if (isSuperAdmin)
                FilledButton.tonalIcon(
                  onPressed: () => context.go('/backup'),
                  icon: const Icon(Icons.backup_outlined, size: 18),
                  label: const Text('Backup & Restore'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
