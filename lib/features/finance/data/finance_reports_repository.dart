import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/finance_models.dart';

class FinanceReportsRepository {
  FinanceReportsRepository(this._db);

  final AppDatabase _db;

  Future<FinanceDashboardSummary> getDashboardSummary() async {
    final tb = await getTrialBalance();
    var totalIncome = 0;
    var totalExpenses = 0;
    for (final r in tb) {
      if (r.groupType == 'INCOME') {
        totalIncome += r.netBalancePaise;
      } else if (r.groupType == 'EXPENSE') {
        totalExpenses += r.netBalancePaise;
      }
    }

    final cbAccts = await _db.select(_db.cashBankAccounts).get();
    var cashBal = 0;
    var bankBal = 0;
    var onlineBal = 0;
    for (final a in cbAccts) {
      switch (a.accountType) {
        case 'CASH':
          cashBal += a.currentBalancePaise;
          break;
        case 'BANK':
          bankBal += a.currentBalancePaise;
          break;
        case 'ONLINE_CLEARING':
          onlineBal += a.currentBalancePaise;
          break;
      }
    }

    final bills = await (_db.select(_db.monthlyBills)
          ..where((b) => b.status.isIn(const ['FINALISED', 'PARTIALLY_PAID'])))
        .get();
    var receivables = bills.fold<int>(
        0, (s, b) => s + (b.netPayablePaise - b.paidAmountPaise));

    final guestInvs = await (_db.select(_db.guestInvoices)
          ..where((g) => g.status.isIn(const ['ISSUED', 'PARTIALLY_PAID'])))
        .get();
    receivables += guestInvs.fold<int>(
        0, (s, g) => s + (g.totalAmountPaise - g.paidAmountPaise));

    final supInvs = await (_db.select(_db.supplierInvoices)
          ..where((i) => i.status.isIn(const ['POSTED', 'PARTIALLY_PAID'])))
        .get();
    final payables = supInvs.fold<int>(
        0, (s, i) => s + (i.totalAmountPaise - i.paidAmountPaise));

    final advs = await (_db.select(_db.memberAdvances)
          ..where((a) => a.balancePaise.isBiggerThanValue(0)))
        .get();
    final advances = advs.fold<int>(0, (s, a) => s + a.balancePaise);

    final nowIst = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final currentMonth =
        '${nowIst.year}-${nowIst.month.toString().padLeft(2, '0')}';
    final period = await (_db.select(_db.financialPeriods)
          ..where((p) => p.periodMonth.equals(currentMonth)))
        .getSingleOrNull();

    return FinanceDashboardSummary(
      totalIncomePaise: totalIncome,
      totalExpensesPaise: totalExpenses,
      cashBalancePaise: cashBal,
      bankBalancePaise: bankBal,
      onlineClearingBalancePaise: onlineBal,
      outstandingReceivablesPaise: receivables,
      supplierPayablesPaise: payables,
      memberAdvancesPaise: advances,
      currentPeriodMonth: currentMonth,
      currentPeriodStatus: period?.status ?? 'OPEN',
    );
  }

  Future<List<TrialBalanceRow>> getTrialBalance({
    String? fromDate,
    String? toDate,
  }) async {
    final groups = await _db.select(_db.accountGroups).get();
    final groupMap = {for (final g in groups) g.id: g};
    final accounts = await (_db.select(_db.chartOfAccounts)
          ..orderBy([(a) => OrderingTerm.asc(a.accountCode)]))
        .get();

    var entriesQuery = _db.select(_db.journalEntries);
    if (fromDate != null) {
      entriesQuery = entriesQuery
        ..where((j) => j.entryDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      entriesQuery = entriesQuery
        ..where((j) => j.entryDate.isSmallerOrEqualValue(toDate));
    }
    final entries = await entriesQuery.get();
    final entryIds = entries.map((e) => e.id).toSet();

    final lines = entryIds.isEmpty
        ? <JournalEntryLine>[]
        : await (_db.select(_db.journalEntryLines)
              ..where((l) => l.journalEntryId.isIn(entryIds)))
            .get();

    final debitByAcct = <String, int>{};
    final creditByAcct = <String, int>{};
    for (final l in lines) {
      debitByAcct[l.accountId] =
          (debitByAcct[l.accountId] ?? 0) + l.debitPaise;
      creditByAcct[l.accountId] =
          (creditByAcct[l.accountId] ?? 0) + l.creditPaise;
    }

    return accounts.map((a) {
      final grp = groupMap[a.accountGroupId]!;
      return TrialBalanceRow(
        accountId: a.id,
        accountCode: a.accountCode,
        accountName: a.accountName,
        groupType: grp.groupType,
        normalBalance: a.normalBalance,
        totalDebitPaise: debitByAcct[a.id] ?? 0,
        totalCreditPaise: creditByAcct[a.id] ?? 0,
      );
    }).toList();
  }

  Future<List<GeneralLedgerRow>> getGeneralLedger(
    String accountId, {
    String? fromDate,
    String? toDate,
  }) async {
    final acct = await (_db.select(_db.chartOfAccounts)
          ..where((a) => a.id.equals(accountId)))
        .getSingle();

    final lines = await (_db.select(_db.journalEntryLines)
          ..where((l) => l.accountId.equals(accountId)))
        .get();
    if (lines.isEmpty) return [];

    final entryIds = lines.map((l) => l.journalEntryId).toSet();
    final entries = await (_db.select(_db.journalEntries)
          ..where((j) => j.id.isIn(entryIds))
          ..orderBy([
            (j) => OrderingTerm.asc(j.entryDate),
            (j) => OrderingTerm.asc(j.postedAt),
          ]))
        .get();
    final entryMap = {for (final e in entries) e.id: e};

    final filtered = lines
        .where((l) {
          final e = entryMap[l.journalEntryId];
          if (e == null) return false;
          if (fromDate != null && e.entryDate.compareTo(fromDate) < 0) {
            return false;
          }
          if (toDate != null && e.entryDate.compareTo(toDate) > 0) {
            return false;
          }
          return true;
        })
        .toList()
      ..sort((a, b) {
        final ea = entryMap[a.journalEntryId]!;
        final eb = entryMap[b.journalEntryId]!;
        final cmp = ea.entryDate.compareTo(eb.entryDate);
        return cmp != 0 ? cmp : ea.postedAt.compareTo(eb.postedAt);
      });

    var running = 0;
    return filtered.map((l) {
      final e = entryMap[l.journalEntryId]!;
      running += acct.normalBalance == 'DEBIT'
          ? (l.debitPaise - l.creditPaise)
          : (l.creditPaise - l.debitPaise);
      return GeneralLedgerRow(
        entryNo: e.entryNo,
        entryDate: e.entryDate,
        narration: l.description ?? e.narration,
        sourceType: e.sourceType,
        debitPaise: l.debitPaise,
        creditPaise: l.creditPaise,
        runningBalancePaise: running,
      );
    }).toList();
  }

  Future<IncomeExpenditureReport> getIncomeAndExpenditure({
    String? fromDate,
    String? toDate,
  }) async {
    final tb = await getTrialBalance(fromDate: fromDate, toDate: toDate);
    final inc = tb.where((r) => r.groupType == 'INCOME').toList();
    final exp = tb.where((r) => r.groupType == 'EXPENSE').toList();
    final totalInc = inc.fold<int>(0, (s, r) => s + r.netBalancePaise);
    final totalExp = exp.fold<int>(0, (s, r) => s + r.netBalancePaise);
    return IncomeExpenditureReport(
      incomeRows: inc,
      expenseRows: exp,
      totalIncomePaise: totalInc,
      totalExpensePaise: totalExp,
      netSurplusPaise: totalInc - totalExp,
    );
  }

  Future<BalanceSheetReport> getBalanceSheet({String? asOfDate}) async {
    final tb = await getTrialBalance(toDate: asOfDate);
    final ie = await getIncomeAndExpenditure(toDate: asOfDate);
    final assets = tb.where((r) => r.groupType == 'ASSET').toList();
    final liab = tb.where((r) => r.groupType == 'LIABILITY').toList();
    final eq = tb.where((r) => r.groupType == 'EQUITY').toList();
    final totalA = assets.fold<int>(0, (s, r) => s + r.netBalancePaise);
    final totalL = liab.fold<int>(0, (s, r) => s + r.netBalancePaise);
    final totalE =
        eq.fold<int>(0, (s, r) => s + r.netBalancePaise) + ie.netSurplusPaise;
    return BalanceSheetReport(
      assetRows: assets,
      liabilityRows: liab,
      equityRows: eq,
      totalAssetsPaise: totalA,
      totalLiabilitiesPaise: totalL,
      totalEquityPlusSurplusPaise: totalE,
    );
  }

  Future<CashFlowSummary> getCashFlowStatement({
    String? fromDate,
    String? toDate,
  }) async {
    var query = _db.select(_db.cashBankTransactions);
    if (fromDate != null) {
      query = query
        ..where((t) => t.transactionDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      query = query
        ..where((t) => t.transactionDate.isSmallerOrEqualValue(toDate));
    }
    final txs = await query.get();
    var inflows = 0;
    var outflows = 0;
    for (final tx in txs) {
      if (tx.transactionType == 'DEPOSIT') {
        inflows += tx.amountPaise;
      } else {
        outflows += tx.amountPaise;
      }
    }
    final accts = await _db.select(_db.cashBankAccounts).get();
    final closing =
        accts.fold<int>(0, (s, a) => s + a.currentBalancePaise);
    return CashFlowSummary(
      totalInflowsPaise: inflows,
      totalOutflowsPaise: outflows,
      netCashFlowPaise: inflows - outflows,
      closingCashAndBankPaise: closing,
    );
  }

  Future<List<CashBankTransaction>> getCashOrBankBook(
    String cashBankAccountId, {
    String? fromDate,
    String? toDate,
  }) async {
    var q = _db.select(_db.cashBankTransactions)
      ..where((t) => t.cashBankAccountId.equals(cashBankAccountId));
    if (fromDate != null) {
      q = q..where((t) => t.transactionDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      q = q..where((t) => t.transactionDate.isSmallerOrEqualValue(toDate));
    }
    q = q..orderBy([(t) => OrderingTerm.asc(t.transactionAt)]);
    return q.get();
  }

  Future<List<Expense>> getExpenseReport({
    String? fromDate,
    String? toDate,
  }) async {
    var q = _db.select(_db.expenses);
    if (fromDate != null) {
      q = q..where((e) => e.expenseDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null) {
      q = q..where((e) => e.expenseDate.isSmallerOrEqualValue(toDate));
    }
    q = q..orderBy([(e) => OrderingTerm.desc(e.expenseDate)]);
    return q.get();
  }
}
