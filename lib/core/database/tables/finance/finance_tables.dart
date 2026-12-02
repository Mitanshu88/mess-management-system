import 'package:drift/drift.dart';

import '../staff_users.dart';

class FinancialYears extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()(); // e.g. FY2026-27

  TextColumn get name => text()();

  TextColumn get startDate => text()(); // YYYY-04-01

  TextColumn get endDate => text()(); // YYYY-03-31

  TextColumn get status => text().withDefault(const Constant('OPEN'))(); // OPEN | CLOSED

  TextColumn get closedBy => text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get closedAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class FinancialPeriods extends Table {
  TextColumn get id => text()();

  TextColumn get financialYearId => text().references(FinancialYears, #id)();

  TextColumn get periodMonth => text().unique()(); // YYYY-MM

  IntColumn get periodNumber => integer()(); // 1 (Apr) .. 12 (Mar)

  TextColumn get startDate => text()();

  TextColumn get endDate => text()();

  TextColumn get status =>
      text().withDefault(const Constant('OPEN'))(); // OPEN | CLOSED | REOPENED

  TextColumn get closedBy => text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get closedAt => dateTime().nullable()();

  TextColumn get reopenedBy => text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get reopenedAt => dateTime().nullable()();

  TextColumn get reopenReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class AccountGroups extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text()();

  /// ASSET | LIABILITY | INCOME | EXPENSE | EQUITY
  TextColumn get groupType => text()();

  /// DEBIT | CREDIT
  TextColumn get normalBalance => text()();

  IntColumn get displayOrder => integer().withDefault(const Constant(0))();

  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class ChartOfAccounts extends Table {
  TextColumn get id => text()();

  TextColumn get accountCode => text().unique()();

  TextColumn get accountName => text()();

  TextColumn get accountGroupId => text().references(AccountGroups, #id)();

  TextColumn get parentAccountId => text().nullable()();

  /// DEBIT | CREDIT
  TextColumn get normalBalance => text()();

  BoolColumn get isSystemAccount =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  TextColumn get description => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class JournalEntries extends Table {
  TextColumn get id => text()();

  TextColumn get entryNo => text().unique()();

  TextColumn get financialPeriodId =>
      text().references(FinancialPeriods, #id)();

  TextColumn get entryDate => text()(); // YYYY-MM-DD

  TextColumn get sourceType => text().nullable()();

  TextColumn get sourceId => text().nullable()();

  TextColumn get narration => text()();

  IntColumn get totalDebitPaise => integer()();

  IntColumn get totalCreditPaise => integer()();

  /// POSTED | REVERSED
  TextColumn get status => text().withDefault(const Constant('POSTED'))();

  TextColumn get reversalOfEntryId => text().nullable()();

  TextColumn get postedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get postedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class JournalEntryLines extends Table {
  TextColumn get id => text()();

  TextColumn get journalEntryId => text().references(JournalEntries, #id)();

  IntColumn get lineNo => integer()();

  TextColumn get accountId => text().references(ChartOfAccounts, #id)();

  IntColumn get debitPaise => integer().withDefault(const Constant(0))();

  IntColumn get creditPaise => integer().withDefault(const Constant(0))();

  TextColumn get description => text().nullable()();

  TextColumn get memberId => text().nullable()();

  TextColumn get supplierId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class AccountingMappings extends Table {
  TextColumn get id => text()();

  TextColumn get eventCode => text().unique()();

  TextColumn get eventName => text()();

  TextColumn get debitAccountId => text().references(ChartOfAccounts, #id)();

  TextColumn get creditAccountId => text().references(ChartOfAccounts, #id)();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  TextColumn get description => text().nullable()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class AccountPeriodClosures extends Table {
  TextColumn get id => text()();

  TextColumn get financialPeriodId =>
      text().references(FinancialPeriods, #id)();

  IntColumn get totalJournalsCount => integer()();

  IntColumn get totalDebitPaise => integer()();

  IntColumn get totalCreditPaise => integer()();

  TextColumn get closedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get closedAt => dateTime()();

  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class AccountPeriodReopenings extends Table {
  TextColumn get id => text()();

  TextColumn get financialPeriodId =>
      text().references(FinancialPeriods, #id)();

  TextColumn get reason => text()();

  TextColumn get reopenedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reopenedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class TaxConfigurations extends Table {
  TextColumn get id => text()();

  TextColumn get taxCode => text().unique()();

  TextColumn get taxName => text()();

  /// Basis points: 500 = 5.00%, 1800 = 18.00%
  IntColumn get rateBps => integer()();

  TextColumn get effectiveFromDate => text()();

  TextColumn get effectiveToDate => text().nullable()();

  TextColumn get taxAccountId => text().references(ChartOfAccounts, #id)();

  /// ALL | BAR | SUPPLIER | EXPENSE
  TextColumn get appliesToModule =>
      text().withDefault(const Constant('ALL'))();

  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class TaxTransactions extends Table {
  TextColumn get id => text()();

  TextColumn get taxConfigurationId =>
      text().references(TaxConfigurations, #id)();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text()();

  TextColumn get transactionDate => text()();

  IntColumn get taxableAmountPaise => integer()();

  IntColumn get taxAmountPaise => integer()();

  TextColumn get journalEntryId =>
      text().nullable().references(JournalEntries, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
