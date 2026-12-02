import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'finance_tables.dart';

class CashBankAccounts extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text().unique()();

  /// CASH | BANK | ONLINE_CLEARING | CHEQUE_CLEARING
  TextColumn get accountType => text()();

  TextColumn get coaAccountId =>
      text().unique().references(ChartOfAccounts, #id)();

  TextColumn get bankName => text().nullable()();

  TextColumn get accountNumberMasked => text().nullable()();

  IntColumn get openingBalancePaise => integer().withDefault(const Constant(0))();

  IntColumn get currentBalancePaise => integer().withDefault(const Constant(0))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class CashBankTransactions extends Table {
  TextColumn get id => text()();

  TextColumn get cashBankAccountId =>
      text().references(CashBankAccounts, #id)();

  /// DEPOSIT | WITHDRAWAL
  TextColumn get transactionType => text()();

  IntColumn get amountPaise => integer()();

  IntColumn get runningBalancePaise => integer()();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text()();

  TextColumn get referenceNo => text().nullable()();

  TextColumn get description => text()();

  TextColumn get journalEntryId =>
      text().nullable().references(JournalEntries, #id)();

  TextColumn get transactionDate => text()(); // YYYY-MM-DD

  DateTimeColumn get transactionAt => dateTime()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  @override
  Set<Column> get primaryKey => {id};
}

class ExpenseCategories extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text()();

  TextColumn get expenseAccountId => text().references(ChartOfAccounts, #id)();

  IntColumn get approvalThresholdPaise =>
      integer().withDefault(const Constant(500000))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class Expenses extends Table {
  TextColumn get id => text()();

  TextColumn get expenseNo => text().unique()();

  TextColumn get expenseCategoryId =>
      text().references(ExpenseCategories, #id)();

  TextColumn get expenseDate => text()(); // YYYY-MM-DD

  TextColumn get vendorName => text()();

  TextColumn get description => text()();

  IntColumn get amountPaise => integer()();

  IntColumn get taxAmountPaise => integer().withDefault(const Constant(0))();

  IntColumn get totalAmountPaise => integer()();

  TextColumn get attachmentPath => text().nullable()();

  TextColumn get attachmentName => text().nullable()();

  /// DRAFT | PENDING_APPROVAL | APPROVED | REJECTED | PAID | CANCELLED
  TextColumn get status => text().withDefault(const Constant('DRAFT'))();

  TextColumn get approvalRequestId => text().nullable()();

  TextColumn get journalEntryId =>
      text().nullable().references(JournalEntries, #id)();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ExpenseApprovals extends Table {
  TextColumn get id => text()();

  TextColumn get expenseId => text().references(Expenses, #id)();

  /// APPROVED | REJECTED | OVERRIDE_APPROVED
  TextColumn get decision => text()();

  BoolColumn get isOverride => boolean().withDefault(const Constant(false))();

  TextColumn get reason => text().nullable()();

  TextColumn get decidedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get decidedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ExpensePayments extends Table {
  TextColumn get id => text()();

  TextColumn get expenseId => text().references(Expenses, #id)();

  TextColumn get cashBankAccountId =>
      text().references(CashBankAccounts, #id)();

  TextColumn get paymentMethodCode => text()();

  TextColumn get paymentDate => text()();

  IntColumn get amountPaise => integer()();

  TextColumn get referenceNo => text().nullable()();

  TextColumn get journalEntryId =>
      text().nullable().references(JournalEntries, #id)();

  TextColumn get paidBy => text().references(StaffUsers, #id)();

  DateTimeColumn get paidAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BankReconciliations extends Table {
  TextColumn get id => text()();

  TextColumn get cashBankAccountId =>
      text().references(CashBankAccounts, #id)();

  TextColumn get periodMonth => text()(); // YYYY-MM

  TextColumn get statementDate => text()(); // YYYY-MM-DD

  IntColumn get statementClosingBalancePaise => integer()();

  IntColumn get bookClosingBalancePaise => integer()();

  IntColumn get differencePaise => integer()();

  /// DRAFT | RECONCILED
  TextColumn get status => text().withDefault(const Constant('DRAFT'))();

  TextColumn get adjustmentReason => text().nullable()();

  TextColumn get reconciledBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reconciledAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BankReconciliationItems extends Table {
  TextColumn get id => text()();

  TextColumn get bankReconciliationId =>
      text().references(BankReconciliations, #id)();

  TextColumn get cashBankTransactionId =>
      text().nullable().references(CashBankTransactions, #id)();

  TextColumn get statementDate => text()();

  TextColumn get statementDescription => text()();

  TextColumn get statementReference => text().nullable()();

  IntColumn get statementAmountPaise => integer()();

  /// DEPOSIT | WITHDRAWAL
  TextColumn get direction => text()();

  /// MATCHED | UNMATCHED_STATEMENT | UNMATCHED_BOOK | ADJUSTED
  TextColumn get matchStatus => text()();

  TextColumn get adjustmentReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class CashReconciliations extends Table {
  TextColumn get id => text()();

  TextColumn get cashBankAccountId =>
      text().references(CashBankAccounts, #id)();

  TextColumn get reconciliationDate => text()(); // YYYY-MM-DD

  IntColumn get openingCashPaise => integer()();

  IntColumn get cashReceiptsPaise => integer()();

  IntColumn get cashPaymentsPaise => integer()();

  IntColumn get expectedClosingPaise => integer()();

  IntColumn get actualCountedPaise => integer()();

  IntColumn get variancePaise => integer()();

  TextColumn get adjustmentReason => text().nullable()();

  /// MATCHED | DISCREPANCY | ADJUSTED
  TextColumn get status => text()();

  TextColumn get reconciledBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reconciledAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
