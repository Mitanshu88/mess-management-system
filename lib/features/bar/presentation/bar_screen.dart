import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/presentation/member_providers.dart';
import '../domain/bar_models.dart';
import 'bar_providers.dart';

class BarScreen extends ConsumerStatefulWidget {
  const BarScreen({super.key});

  @override
  ConsumerState<BarScreen> createState() => _BarScreenState();
}

class _BarScreenState extends ConsumerState<BarScreen>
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

  void _refresh() {
    ref.invalidate(barItemsViewProvider);
    ref.invalidate(barSalesViewProvider);
  }

  Future<void> _showNewSaleDialog() async {
    final items = await ref.read(barItemsViewProvider.future);
    final activeItems =
        items.where((i) => i.isActive && i.barStoreStockScaled > 0).toList();
    if (activeItems.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No active bar items with available BAR_STORE stock.'),
          ),
        );
      }
      return;
    }

    final members = await ref.read(
      memberSearchResultsProvider(const MemberSearchFilter(status: 'ACTIVE'))
          .future,
    );

    var selectedItemId = activeItems.first.id;
    String? selectedMemberId;
    var paymentMode = 'CASH';
    final qtyCtrl = TextEditingController(text: '1');

    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Bar Sale (POS)'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedItemId,
                decoration: const InputDecoration(labelText: 'Bar Item *'),
                items: activeItems
                    .map(
                      (i) => DropdownMenuItem(
                        value: i.id,
                        child: Text(
                          '${i.name} (₹${(i.currentPricePaise / 100).toStringAsFixed(2)})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) selectedItemId = v;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(labelText: 'Quantity *'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                initialValue: selectedMemberId,
                decoration: const InputDecoration(
                  labelText: 'Member (Required for Member Account)',
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Walk-in')),
                  ...members.map(
                    (m) => DropdownMenuItem(
                      value: m.id,
                      child: Text('${m.memberCode} - ${m.fullName}'),
                    ),
                  ),
                ],
                onChanged: (v) => selectedMemberId = v,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: paymentMode,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: const [
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  DropdownMenuItem(value: 'ONLINE', child: Text('Online')),
                  DropdownMenuItem(
                    value: 'MEMBER_ACCOUNT',
                    child: Text('Member Account'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) paymentMode = v;
                },
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Post Sale'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final actorId = ref.read(authControllerProvider).value?.session?.userId;
      if (actorId != null) {
        final item = activeItems.firstWhere((i) => i.id == selectedItemId);
        final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
        final totalPaise = qty * item.currentPricePaise;
        final repo = await ref.read(barRepositoryProvider.future);
        await repo.createBarSale(
          soldByUserId: actorId,
          saleType: 'STANDARD',
          memberId: selectedMemberId,
          items: [
            BarSaleItemInput(
              barItemId: item.id,
              quantityScaled: qty * 10000,
            ),
          ],
          memberAccountPaise: paymentMode == 'MEMBER_ACCOUNT' ? totalPaise : 0,
          directPayments: paymentMode == 'MEMBER_ACCOUNT'
              ? const []
              : [
                  BarPaymentSplitInput(
                    paymentMethodCode: paymentMode,
                    amountPaise: totalPaise,
                  ),
                ],
        );
        _refresh();
      }
    }
    qtyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(barItemsViewProvider);
    final salesAsync = ref.watch(barSalesViewProvider);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Bar Management',
            subtitle: 'Shared BAR_STORE FIFO inventory, POS sales, and reversals.',
            trailing: FilledButton.icon(
              onPressed: _showNewSaleDialog,
              icon: const Icon(Icons.point_of_sale, size: 18),
              label: const Text('New Bar Sale'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(text: 'Sales History'),
              Tab(text: 'Bar Items & Prices'),
              Tab(text: 'Cash Reconciliation'),
              Tab(text: 'Reports'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSalesTab(salesAsync),
                _buildItemsTab(itemsAsync),
                _buildReconciliationTab(),
                _buildReportsTab(salesAsync),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesTab(AsyncValue<List<BarSaleView>> salesAsync) {
    return salesAsync.when(
      loading: () => const LoadingStateView(message: 'Loading bar sales...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (sales) {
        if (sales.isEmpty) {
          return EmptyStateView(
            title: 'No Bar Sales Yet',
            subtitle: 'Post a Bar POS transaction to get started.',
            action: FilledButton(
              onPressed: _showNewSaleDialog,
              child: const Text('New Bar Sale'),
            ),
          );
        }
        return ListView.separated(
          itemCount: sales.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final s = sales[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${s.transactionNo} · ${s.saleType} (${s.status})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${s.memberName ?? s.customerName ?? 'Walk-in'} · ${s.saleDate}',
                ),
                trailing: Text(
                  '₹${(s.totalPaise / 100).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildItemsTab(AsyncValue<List<BarItemView>> itemsAsync) {
    return itemsAsync.when(
      loading: () => const LoadingStateView(message: 'Loading bar items...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyStateView(
            title: 'No Bar Items Configured',
            subtitle: 'Link inventory items to Bar items to sell.',
          );
        }
        return ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final i = items[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${i.itemCode} · ${i.name}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${i.categoryName} · Stock: ${(i.barStoreStockScaled / 10000).toStringAsFixed(2)} ${i.unitCode}',
                ),
                trailing: Text(
                  '₹${(i.currentPricePaise / 100).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReconciliationTab() {
    final cashCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final today = DateUtilities.todayIstIsoDate();

    return SingleChildScrollView(
      child: EnterpriseCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Daily Cash Reconciliation ($today)',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: cashCtrl,
              decoration: const InputDecoration(
                labelText: 'Actual Cash Counted (INR)',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Discrepancy Reason (if any)',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () async {
                final actorId =
                    ref.read(authControllerProvider).value?.session?.userId;
                if (actorId == null) return;
                final actualPaise =
                    ((double.tryParse(cashCtrl.text.trim()) ?? 0) * 100)
                        .round();
                final repo = await ref.read(barRepositoryProvider.future);
                final res = await repo.reconcileDailyCash(
                  reconciliationDate: today,
                  actualCashPaise: actualPaise,
                  discrepancyReason: reasonCtrl.text,
                  actorUserId: actorId,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Reconciled: Expected ₹${(res.expectedCashPaise / 100).toStringAsFixed(2)}, Variance ₹${(res.variancePaise / 100).toStringAsFixed(2)}',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Submit Reconciliation'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsTab(AsyncValue<List<BarSaleView>> salesAsync) {
    final sales = salesAsync.value ?? [];
    final totalPaise = sales
        .where((s) => s.status != 'REVERSED')
        .fold<int>(0, (s, item) => s + item.totalPaise);
    return EnterpriseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Bar Sales Summary',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Total Transactions: ${sales.length}'),
          Text('Net Sales: ₹${(totalPaise / 100).toStringAsFixed(2)}'),
        ],
      ),
    );
  }
}
