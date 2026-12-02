import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/accounting_repository.dart';
import '../data/finance_operations_repository.dart';
import '../data/finance_reports_repository.dart';
import '../domain/finance_models.dart';

final accountingRepositoryProvider =
    FutureProvider<AccountingRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return AccountingRepository(db);
});

final financeOperationsRepositoryProvider =
    FutureProvider<FinanceOperationsRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final acct = await ref.watch(accountingRepositoryProvider.future);
  return FinanceOperationsRepository(db, accountingRepository: acct);
});

final financeReportsRepositoryProvider =
    FutureProvider<FinanceReportsRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return FinanceReportsRepository(db);
});

final financeDashboardProvider =
    FutureProvider<FinanceDashboardSummary>((ref) async {
  final repo = await ref.watch(financeReportsRepositoryProvider.future);
  return repo.getDashboardSummary();
});

final trialBalanceProvider =
    FutureProvider<List<TrialBalanceRow>>((ref) async {
  final repo = await ref.watch(financeReportsRepositoryProvider.future);
  return repo.getTrialBalance();
});

final incomeExpenditureProvider =
    FutureProvider<IncomeExpenditureReport>((ref) async {
  final repo = await ref.watch(financeReportsRepositoryProvider.future);
  return repo.getIncomeAndExpenditure();
});

final balanceSheetProvider = FutureProvider<BalanceSheetReport>((ref) async {
  final repo = await ref.watch(financeReportsRepositoryProvider.future);
  return repo.getBalanceSheet();
});

final cashFlowProvider = FutureProvider<CashFlowSummary>((ref) async {
  final repo = await ref.watch(financeReportsRepositoryProvider.future);
  return repo.getCashFlowStatement();
});

final journalEntriesProvider = FutureProvider<List<JournalEntry>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.journalEntries)
        ..orderBy([(j) => OrderingTerm.desc(j.postedAt)]))
      .get();
});

final chartOfAccountsProvider =
    FutureProvider<List<ChartOfAccount>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.chartOfAccounts)
        ..orderBy([(a) => OrderingTerm.asc(a.accountCode)]))
      .get();
});

final accountGroupsProvider = FutureProvider<List<AccountGroup>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.accountGroups)
        ..orderBy([(g) => OrderingTerm.asc(g.displayOrder)]))
      .get();
});

final financialPeriodsProvider =
    FutureProvider<List<FinancialPeriod>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.financialPeriods)
        ..orderBy([(p) => OrderingTerm.asc(p.periodMonth)]))
      .get();
});

final expensesProvider = FutureProvider<List<Expense>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.expenses)
        ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]))
      .get();
});

final expenseCategoriesProvider =
    FutureProvider<List<ExpenseCategory>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.expenseCategories)
        ..where((c) => c.isActive.equals(true)))
      .get();
});

final cashBankAccountsProvider =
    FutureProvider<List<CashBankAccount>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return (db.select(db.cashBankAccounts)
        ..orderBy([(a) => OrderingTerm.asc(a.code)]))
      .get();
});

final taxConfigurationsProvider =
    FutureProvider<List<TaxConfiguration>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return db.select(db.taxConfigurations).get();
});
