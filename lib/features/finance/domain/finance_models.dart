class JournalLineInput {
  const JournalLineInput({
    required this.accountId,
    this.debitPaise = 0,
    this.creditPaise = 0,
    this.description,
    this.memberId,
    this.supplierId,
  });

  final String accountId;
  final int debitPaise;
  final int creditPaise;
  final String? description;
  final String? memberId;
  final String? supplierId;
}

class TrialBalanceRow {
  const TrialBalanceRow({
    required this.accountId,
    required this.accountCode,
    required this.accountName,
    required this.groupType,
    required this.normalBalance,
    required this.totalDebitPaise,
    required this.totalCreditPaise,
  });

  final String accountId;
  final String accountCode;
  final String accountName;
  final String groupType;
  final String normalBalance;
  final int totalDebitPaise;
  final int totalCreditPaise;

  int get netBalancePaise => normalBalance == 'DEBIT'
      ? totalDebitPaise - totalCreditPaise
      : totalCreditPaise - totalDebitPaise;
}

class GeneralLedgerRow {
  const GeneralLedgerRow({
    required this.entryNo,
    required this.entryDate,
    required this.narration,
    required this.sourceType,
    required this.debitPaise,
    required this.creditPaise,
    required this.runningBalancePaise,
  });

  final String entryNo;
  final String entryDate;
  final String narration;
  final String? sourceType;
  final int debitPaise;
  final int creditPaise;
  final int runningBalancePaise;
}

class FinanceDashboardSummary {
  const FinanceDashboardSummary({
    required this.totalIncomePaise,
    required this.totalExpensesPaise,
    required this.cashBalancePaise,
    required this.bankBalancePaise,
    required this.onlineClearingBalancePaise,
    required this.outstandingReceivablesPaise,
    required this.supplierPayablesPaise,
    required this.memberAdvancesPaise,
    required this.currentPeriodMonth,
    required this.currentPeriodStatus,
  });

  final int totalIncomePaise;
  final int totalExpensesPaise;
  final int cashBalancePaise;
  final int bankBalancePaise;
  final int onlineClearingBalancePaise;
  final int outstandingReceivablesPaise;
  final int supplierPayablesPaise;
  final int memberAdvancesPaise;
  final String currentPeriodMonth;
  final String currentPeriodStatus;
}

class IncomeExpenditureReport {
  const IncomeExpenditureReport({
    required this.incomeRows,
    required this.expenseRows,
    required this.totalIncomePaise,
    required this.totalExpensePaise,
    required this.netSurplusPaise,
  });

  final List<TrialBalanceRow> incomeRows;
  final List<TrialBalanceRow> expenseRows;
  final int totalIncomePaise;
  final int totalExpensePaise;
  final int netSurplusPaise;
}

class BalanceSheetReport {
  const BalanceSheetReport({
    required this.assetRows,
    required this.liabilityRows,
    required this.equityRows,
    required this.totalAssetsPaise,
    required this.totalLiabilitiesPaise,
    required this.totalEquityPlusSurplusPaise,
  });

  final List<TrialBalanceRow> assetRows;
  final List<TrialBalanceRow> liabilityRows;
  final List<TrialBalanceRow> equityRows;
  final int totalAssetsPaise;
  final int totalLiabilitiesPaise;
  final int totalEquityPlusSurplusPaise;
}

class CashFlowSummary {
  const CashFlowSummary({
    required this.totalInflowsPaise,
    required this.totalOutflowsPaise,
    required this.netCashFlowPaise,
    required this.closingCashAndBankPaise,
  });

  final int totalInflowsPaise;
  final int totalOutflowsPaise;
  final int netCashFlowPaise;
  final int closingCashAndBankPaise;
}
