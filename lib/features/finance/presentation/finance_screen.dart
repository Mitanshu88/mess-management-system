import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../auth/presentation/auth_providers.dart';
import 'finance_providers.dart';

String _fmtPaise(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen>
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
    ref.invalidate(financeDashboardProvider);
    ref.invalidate(trialBalanceProvider);
    ref.invalidate(incomeExpenditureProvider);
    ref.invalidate(balanceSheetProvider);
    ref.invalidate(cashFlowProvider);
    ref.invalidate(journalEntriesProvider);
    ref.invalidate(chartOfAccountsProvider);
    ref.invalidate(financialPeriodsProvider);
    ref.invalidate(expensesProvider);
    ref.invalidate(cashBankAccountsProvider);
    ref.invalidate(taxConfigurationsProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance & Accounting'),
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
            Tab(text: 'Dashboard'),
            Tab(text: 'Ledger & COA'),
            Tab(text: 'Expenses'),
            Tab(text: 'Cash & Bank'),
            Tab(text: 'Periods & Reports'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _DashboardTab(onRefresh: _refreshAll),
          _LedgerCoaTab(onRefresh: _refreshAll),
          _ExpensesTab(onRefresh: _refreshAll),
          _CashBankTab(onRefresh: _refreshAll),
          _PeriodsReportsTab(onRefresh: _refreshAll),
        ],
      ),
    );
  }
}

class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSummary = ref.watch(financeDashboardProvider);
    return asyncSummary.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (s) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Period: ${s.currentPeriodMonth} (${s.currentPeriodStatus})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _KpiCard('Total Income', _fmtPaise(s.totalIncomePaise), Colors.green),
                _KpiCard('Total Expenses', _fmtPaise(s.totalExpensesPaise), Colors.red),
                _KpiCard('Cash Balance', _fmtPaise(s.cashBalancePaise), Colors.teal),
                _KpiCard('Bank Balance', _fmtPaise(s.bankBalancePaise), Colors.blue),
                _KpiCard('Online Clearing', _fmtPaise(s.onlineClearingBalancePaise), Colors.indigo),
                _KpiCard('Receivables', _fmtPaise(s.outstandingReceivablesPaise), Colors.orange),
                _KpiCard('Supplier Payables', _fmtPaise(s.supplierPayablesPaise), Colors.deepOrange),
                _KpiCard('Member Advances', _fmtPaise(s.memberAdvancesPaise), Colors.purple),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(
                value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: color, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedgerCoaTab extends ConsumerWidget {
  const _LedgerCoaTab({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journals = ref.watch(journalEntriesProvider);
    final coa = ref.watch(chartOfAccountsProvider);
    final auth = ref.watch(authControllerProvider).value;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Posted Journal Entries',
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          journals.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (list) => list.isEmpty
                ? const Text('No journal entries posted yet.')
                : Column(
                    children: list.take(25).map((j) {
                      return Card(
                        child: ListTile(
                          title: Text('${j.entryNo} • ${j.entryDate}'),
                          subtitle: Text(
                              '${j.narration} (${j.status}) • Dr/Cr ${_fmtPaise(j.totalDebitPaise)}'),
                          trailing: j.status == 'POSTED' &&
                                  auth?.session != null
                              ? TextButton(
                                  onPressed: () async {
                                    await _reverseDialog(context, ref, j,
                                        auth!.session!.userId);
                                  },
                                  child: const Text('Reverse'),
                                )
                              : Text(j.status),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const Divider(height: 32),
          Text('Chart of Accounts',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          coa.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (accounts) => Column(
              children: accounts.map((a) {
                return ListTile(
                  dense: true,
                  leading: Text(a.accountCode,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  title: Text(a.accountName),
                  trailing: Text(a.normalBalance),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _reverseDialog(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
    String userId,
  ) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reverse ${entry.entryNo}'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Mandatory Reason'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reverse')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final repo = await ref.read(accountingRepositoryProvider.future);
      await repo.reverseJournalEntry(
        journalEntryId: entry.id,
        reversalDate: DateUtilities.todayIstIsoDate(),
        reason: ctrl.text.trim(),
        actorUserId: userId,
      );
      onRefresh();
    }
  }
}

class _ExpensesTab extends ConsumerWidget {
  const _ExpensesTab({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expensesProvider);
    final categories = ref.watch(expenseCategoriesProvider);
    final accounts = ref.watch(cashBankAccountsProvider);
    final auth = ref.watch(authControllerProvider).value;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Text('Expenses', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('New Expense'),
                onPressed: () {
                  final cats = categories.value ?? [];
                  if (cats.isEmpty || auth?.session == null) return;
                  _createExpenseDialog(
                      context, ref, cats, auth!.session!.userId);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: expenses.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error: $e'),
              data: (list) => list.isEmpty
                  ? const Center(child: Text('No expenses recorded.'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final exp = list[i];
                        return Card(
                          child: ListTile(
                            title: Text(
                                '${exp.expenseNo} • ${exp.vendorName} • ${_fmtPaise(exp.totalAmountPaise)}'),
                            subtitle: Text(
                                '${exp.expenseDate} • ${exp.description} • ${exp.status}'),
                            trailing: Wrap(
                              spacing: 8,
                              children: [
                                if (exp.status == 'DRAFT' ||
                                    exp.status == 'PENDING_APPROVAL')
                                  TextButton(
                                    onPressed: () async {
                                      try {
                                        final ops = await ref.read(
                                            financeOperationsRepositoryProvider
                                                .future);
                                        await ops.decideExpense(
                                          expenseId: exp.id,
                                          approve: true,
                                          decidedByUserId:
                                              auth!.session!.userId,
                                          reason: 'Approved in UI',
                                        );
                                        onRefresh();
                                      } catch (err) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                                  content: Text('$err')));
                                        }
                                      }
                                    },
                                    child: const Text('Approve'),
                                  ),
                                if (exp.status == 'APPROVED')
                                  FilledButton(
                                    onPressed: () async {
                                      final accts = accounts.value ?? [];
                                      if (accts.isEmpty) return;
                                      final cashAcct = accts.firstWhere(
                                        (a) => a.accountType == 'CASH',
                                        orElse: () => accts.first,
                                      );
                                      final ops = await ref.read(
                                          financeOperationsRepositoryProvider
                                              .future);
                                      await ops.payExpense(
                                        expenseId: exp.id,
                                        cashBankAccountId: cashAcct.id,
                                        paymentMethodCode: 'CASH',
                                        paymentDate:
                                            DateUtilities.todayIstIsoDate(),
                                        paidByUserId: auth!.session!.userId,
                                      );
                                      onRefresh();
                                    },
                                    child: const Text('Pay'),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createExpenseDialog(
    BuildContext context,
    WidgetRef ref,
    List<ExpenseCategory> cats,
    String userId,
  ) async {
    var selectedCat = cats.first.id;
    final vendorCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedCat,
              items: cats
                  .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                  .toList(),
              onChanged: (v) => selectedCat = v ?? selectedCat,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            TextField(
              controller: vendorCtrl,
              decoration: const InputDecoration(labelText: 'Vendor'),
            ),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (₹)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create')),
        ],
      ),
    );

    if (ok == true) {
      final rupees = double.tryParse(amtCtrl.text.trim()) ?? 0;
      if (rupees > 0 && vendorCtrl.text.trim().isNotEmpty) {
        final ops =
            await ref.read(financeOperationsRepositoryProvider.future);
        await ops.createExpense(
          expenseCategoryId: selectedCat,
          expenseDate: DateUtilities.todayIstIsoDate(),
          vendorName: vendorCtrl.text.trim(),
          description: descCtrl.text.trim().isEmpty
              ? vendorCtrl.text.trim()
              : descCtrl.text.trim(),
          amountPaise: (rupees * 100).round(),
          createdByUserId: userId,
          submitForApproval: true,
        );
        onRefresh();
      }
    }
  }
}

class _CashBankTab extends ConsumerWidget {
  const _CashBankTab({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(cashBankAccountsProvider);
    final auth = ref.watch(authControllerProvider).value;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: accounts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Error: $e'),
        data: (list) => ListView.builder(
          itemCount: list.length,
          itemBuilder: (ctx, i) {
            final a = list[i];
            return Card(
              child: ListTile(
                title: Text('${a.name} (${a.accountType})'),
                subtitle: Text('Code: ${a.code}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _fmtPaise(a.currentBalancePaise),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 12),
                    if (a.accountType == 'CASH' && auth?.session != null)
                      OutlinedButton(
                        onPressed: () => _cashReconDialog(
                            context, ref, a, auth!.session!.userId),
                        child: const Text('Reconcile'),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _cashReconDialog(
    BuildContext context,
    WidgetRef ref,
    CashBankAccount acct,
    String userId,
  ) async {
    final amtCtrl = TextEditingController(
        text: (acct.currentBalancePaise / 100).toStringAsFixed(2));
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cash Reconciliation: ${acct.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Book Balance: ${_fmtPaise(acct.currentBalancePaise)}'),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Actual Counted (₹)'),
            ),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                  labelText: 'Adjustment Reason (if variance)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit')),
        ],
      ),
    );
    if (ok == true) {
      final actual = ((double.tryParse(amtCtrl.text.trim()) ?? 0) * 100).round();
      final ops = await ref.read(financeOperationsRepositoryProvider.future);
      await ops.reconcileDailyCash(
        cashBankAccountId: acct.id,
        reconciliationDate: DateUtilities.todayIstIsoDate(),
        actualCountedPaise: actual,
        reconciledByUserId: userId,
        adjustmentReason:
            reasonCtrl.text.trim().isEmpty ? null : reasonCtrl.text.trim(),
        postAdjustmentJournal: reasonCtrl.text.trim().isNotEmpty,
      );
      onRefresh();
    }
  }
}

class _PeriodsReportsTab extends ConsumerWidget {
  const _PeriodsReportsTab({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(financialPeriodsProvider);
    final tb = ref.watch(trialBalanceProvider);
    final ie = ref.watch(incomeExpenditureProvider);
    final bs = ref.watch(balanceSheetProvider);
    final auth = ref.watch(authControllerProvider).value;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Indian Financial Year Periods (Apr - Mar)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          periods.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (list) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: list.map((p) {
                return Chip(
                  label: Text('${p.periodMonth}: ${p.status}'),
                  deleteIcon: p.status != 'CLOSED'
                      ? const Icon(Icons.lock_outline, size: 16)
                      : const Icon(Icons.lock_open, size: 16),
                  onDeleted: auth?.session == null
                      ? null
                      : () async {
                          try {
                            final repo = await ref
                                .read(accountingRepositoryProvider.future);
                            if (p.status != 'CLOSED') {
                              await repo.closePeriod(
                                periodId: p.id,
                                actorUserId: auth!.session!.userId,
                              );
                            } else {
                              await repo.reopenPeriod(
                                periodId: p.id,
                                superAdminUserId: auth!.session!.userId,
                                reason: 'Reopened from Finance UI',
                              );
                            }
                            onRefresh();
                          } catch (err) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('$err')));
                            }
                          }
                        },
                );
              }).toList(),
            ),
          ),
          const Divider(height: 32),
          Text('Income & Expenditure Summary',
              style: Theme.of(context).textTheme.titleMedium),
          ie.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (r) => Text(
              'Income: ${_fmtPaise(r.totalIncomePaise)} | Expenses: ${_fmtPaise(r.totalExpensePaise)} | Net Surplus: ${_fmtPaise(r.netSurplusPaise)}',
            ),
          ),
          const SizedBox(height: 12),
          Text('Balance Sheet Summary',
              style: Theme.of(context).textTheme.titleMedium),
          bs.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (r) => Text(
              'Assets: ${_fmtPaise(r.totalAssetsPaise)} | Liabilities: ${_fmtPaise(r.totalLiabilitiesPaise)} | Equity + Surplus: ${_fmtPaise(r.totalEquityPlusSurplusPaise)}',
            ),
          ),
          const Divider(height: 32),
          Text('Trial Balance',
              style: Theme.of(context).textTheme.titleMedium),
          tb.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (rows) {
              final nonZero = rows
                  .where((r) =>
                      r.totalDebitPaise > 0 || r.totalCreditPaise > 0)
                  .toList();
              if (nonZero.isEmpty) {
                return const Text('No posted balances yet.');
              }
              return Column(
                children: nonZero
                    .map((r) => ListTile(
                          dense: true,
                          title: Text('${r.accountCode} ${r.accountName}'),
                          trailing: Text(
                            'Dr ${_fmtPaise(r.totalDebitPaise)} / Cr ${_fmtPaise(r.totalCreditPaise)}',
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
