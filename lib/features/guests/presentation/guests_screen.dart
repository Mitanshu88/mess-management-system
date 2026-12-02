import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import 'guest_dialogs.dart';
import 'guest_providers.dart';

class GuestsScreen extends ConsumerStatefulWidget {
  const GuestsScreen({super.key});

  @override
  ConsumerState<GuestsScreen> createState() => _GuestsScreenState();
}

class _GuestsScreenState extends ConsumerState<GuestsScreen>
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
    ref.invalidate(permanentGuestsProvider);
    ref.invalidate(guestVisitsProvider);
    ref.invalidate(guestAttendanceProvider);
    ref.invalidate(guestInvoicesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final visitsAsync = ref.watch(guestVisitsProvider);
    final permsAsync = ref.watch(permanentGuestsProvider);
    final attAsync = ref.watch(guestAttendanceProvider);
    final invAsync = ref.watch(guestInvoicesProvider);

    final activeVisitsCount =
        visitsAsync.value?.where((v) => v.status == 'ACTIVE').length ?? 0;
    final permCount =
        permsAsync.value?.where((p) => p.isActive).length ?? 0;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Guest Management',
            subtitle:
                'Active Visits: $activeVisitsCount · Active Permanent Guests: $permCount',
            trailing: Wrap(
              spacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    if (await showPermanentGuestDialog(context)) {
                      _refreshAll();
                    }
                  },
                  icon: const Icon(Icons.badge_outlined, size: 18),
                  label: const Text('New Permanent Guest'),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    if (await showGuestVisitDialog(context)) {
                      _refreshAll();
                    }
                  },
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                  label: const Text('Register Visit'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(text: 'Guest Visits'),
              Tab(text: 'Permanent Guests'),
              Tab(text: 'Attendance History'),
              Tab(text: 'Guest Invoices'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildVisitsTab(visitsAsync),
                _buildPermanentTab(permsAsync),
                _buildAttendanceTab(attAsync),
                _buildInvoicesTab(invAsync),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitsTab(AsyncValue visitsAsync) {
    return visitsAsync.when(
      loading: () => const LoadingStateView(message: 'Loading guest visits...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (visits) {
        if (visits.isEmpty) {
          return const EmptyStateView(
            title: 'No Guest Visits',
            subtitle: 'Register a temporary or permanent guest visit.',
          );
        }
        return ListView.separated(
          itemCount: visits.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final v = visits[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${v.guestName} (${v.guestType}${v.permanentGuestCode != null ? ' · ${v.permanentGuestCode}' : ''})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Sponsor: ${v.sponsorMemberCode} · ${v.visitStartDate} to ${v.visitEndDate} · ${v.billingMode} · ${v.status}',
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    if (v.status == 'ACTIVE' && v.qrActive)
                      IconButton(
                        tooltip: 'Show & Print QR',
                        icon: const Icon(Icons.qr_code_2),
                        onPressed: () async {
                          final repo =
                              await ref.read(guestRepositoryProvider.future);
                          final payload = await repo.getVisitQrPayload(v.id);
                          if (payload != null && context.mounted) {
                            await showGuestQrDialog(context, v, payload);
                          }
                        },
                      ),
                    if (v.status == 'ACTIVE')
                      IconButton(
                        tooltip: 'Cancel Visit',
                        icon: const Icon(
                          Icons.cancel_outlined,
                          color: AppTheme.dangerRed,
                        ),
                        onPressed: () async {
                          final actorId = ref
                              .read(authControllerProvider)
                              .value
                              ?.session
                              ?.userId;
                          if (actorId == null) return;
                          final repo =
                              await ref.read(guestRepositoryProvider.future);
                          await repo.cancelGuestVisit(
                            actorUserId: actorId,
                            guestVisitId: v.id,
                            reason: 'Cancelled by admin',
                          );
                          _refreshAll();
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPermanentTab(AsyncValue permsAsync) {
    return permsAsync.when(
      loading: () =>
          const LoadingStateView(message: 'Loading permanent guests...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (perms) {
        if (perms.isEmpty) {
          return const EmptyStateView(
            title: 'No Permanent Guests',
            subtitle: 'Register reusable permanent guest profiles here.',
          );
        }
        return ListView.separated(
          itemCount: perms.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final p = perms[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${p.guestCode} · ${p.fullName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Mobile: ${p.mobileNumber}${p.defaultSponsorName != null ? ' · Default Sponsor: ${p.defaultSponsorName}' : ''}',
                ),
                trailing: Text(
                  p.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.isActive
                        ? AppTheme.successGreen
                        : AppTheme.dangerRed,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAttendanceTab(AsyncValue attAsync) {
    return attAsync.when(
      loading: () =>
          const LoadingStateView(message: 'Loading guest attendance...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'No Guest Attendance Records',
            subtitle: 'Recorded guest meals will appear here.',
          );
        }
        return ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final a = items[index];
            return Card(
              child: ListTile(
                title: Text('${a.guestName} · ${a.mealTypeName}'),
                subtitle: Text('${a.attendanceDate} · Status: ${a.status}'),
                trailing: Text(
                  '₹${(a.appliedRatePaise / 100).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInvoicesTab(AsyncValue invAsync) {
    return invAsync.when(
      loading: () => const LoadingStateView(message: 'Loading guest invoices...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'No Guest Invoices',
            subtitle: 'Separate guest invoices will appear here.',
          );
        }
        return ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final inv = items[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${inv.invoiceNo} · ${inv.guestName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Date: ${inv.invoiceDate} · Total: ₹${(inv.totalAmountPaise / 100).toStringAsFixed(2)} · Paid: ₹${(inv.paidAmountPaise / 100).toStringAsFixed(2)}',
                ),
                trailing: Text(
                  'Due: ₹${(inv.outstandingPaise / 100).toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: inv.outstandingPaise > 0
                        ? AppTheme.warningAmber
                        : AppTheme.successGreen,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
