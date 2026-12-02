import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../domain/finance_models.dart';

class AccountingRepository {
  AccountingRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;

  static const _uuid = Uuid();

  Future<void> _requireActiveSuperAdmin(String userId) async {
    final user = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null || user.accountStatus != 'ACTIVE') {
      throw StateError('An active Super Admin account is required.');
    }
    final superRole = await (_db.select(_db.userRoles)
          ..where((r) => r.roleCode.equals('SUPER_ADMIN')))
        .getSingle();
    if (user.roleId != superRole.id) {
      throw StateError('Only a Super Admin can perform this action.');
    }
  }

  /// Ensures an Indian Financial Year (1 Apr - 31 Mar) and its 12 monthly periods exist for [dateYyyyMmDd].
  Future<FinancialPeriod> ensurePeriodForDateInTx(String dateYyyyMmDd) async {
    if (dateYyyyMmDd.length < 7) {
      throw ArgumentError('Invalid date format: $dateYyyyMmDd');
    }
    final periodMonth = dateYyyyMmDd.substring(0, 7);
    final existing = await (_db.select(_db.financialPeriods)
          ..where((p) => p.periodMonth.equals(periodMonth)))
        .getSingleOrNull();
    if (existing != null) return existing;

    final parts = periodMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final fyStartYear = month >= 4 ? year : year - 1;
    final fyEndYear = fyStartYear + 1;
    final fyCode =
        'FY$fyStartYear-${(fyEndYear % 100).toString().padLeft(2, '0')}';

    var fy = await (_db.select(_db.financialYears)
          ..where((y) => y.code.equals(fyCode)))
        .getSingleOrNull();
    if (fy == null) {
      final fyId = _uuid.v4();
      await _db.into(_db.financialYears).insert(
            FinancialYearsCompanion.insert(
              id: fyId,
              code: fyCode,
              name:
                  'Financial Year $fyStartYear-${(fyEndYear % 100).toString().padLeft(2, '0')}',
              startDate: '$fyStartYear-04-01',
              endDate: '$fyEndYear-03-31',
              createdAt: DateTime.now().toUtc(),
            ),
          );
      fy = await (_db.select(_db.financialYears)
            ..where((y) => y.id.equals(fyId)))
          .getSingle();
    }

    for (var i = 0; i < 12; i++) {
      final m = ((3 + i) % 12) + 1;
      final y = m >= 4 ? fyStartYear : fyEndYear;
      final days = DateTime(y, m + 1, 0).day;
      final ym = '$y-${m.toString().padLeft(2, '0')}';
      final p = await (_db.select(_db.financialPeriods)
            ..where((fp) => fp.periodMonth.equals(ym)))
          .getSingleOrNull();
      if (p == null) {
        await _db.into(_db.financialPeriods).insert(
              FinancialPeriodsCompanion.insert(
                id: _uuid.v4(),
                financialYearId: fy.id,
                periodMonth: ym,
                periodNumber: i + 1,
                startDate: '$ym-01',
                endDate: '$ym-${days.toString().padLeft(2, '0')}',
              ),
            );
      }
    }

    return (_db.select(_db.financialPeriods)
          ..where((p) => p.periodMonth.equals(periodMonth)))
        .getSingle();
  }

  /// Posts a balanced, immutable double-entry journal entry inside an active transaction.
  Future<String> postJournalInTx({
    required String entryDate,
    required String narration,
    required List<JournalLineInput> lines,
    required String postedByUserId,
    String? sourceType,
    String? sourceId,
    String? reversalOfEntryId,
  }) async {
    if (lines.length < 2) {
      throw ArgumentError('A journal entry requires at least 2 lines.');
    }

    var totalDebit = 0;
    var totalCredit = 0;
    for (final line in lines) {
      if (line.debitPaise < 0 || line.creditPaise < 0) {
        throw ArgumentError('Debit and credit amounts cannot be negative.');
      }
      if ((line.debitPaise > 0) == (line.creditPaise > 0)) {
        throw ArgumentError(
            'Each journal line must have either a debit or a credit amount.');
      }
      totalDebit += line.debitPaise;
      totalCredit += line.creditPaise;
    }

    if (totalDebit <= 0 || totalDebit != totalCredit) {
      throw StateError(
          'Unbalanced journal entry: debit=$totalDebit, credit=$totalCredit.');
    }

    final period = await ensurePeriodForDateInTx(entryDate);
    if (period.status != 'OPEN' && period.status != 'REOPENED') {
      throw StateError(
          'Cannot post journal into closed period ${period.periodMonth}.');
    }

    if (sourceType != null && sourceId != null) {
      final dup = await (_db.select(_db.journalEntries)
            ..where((j) =>
                j.sourceType.equals(sourceType) & j.sourceId.equals(sourceId)))
          .getSingleOrNull();
      if (dup != null) {
        throw StateError(
            'Duplicate journal posting blocked for $sourceType:$sourceId.');
      }
    }

    final entryId = _uuid.v4();
    final entryNo = await _sequences.nextCode('JRN', defaultPadLength: 6);
    final now = DateTime.now().toUtc();

    await _db.into(_db.journalEntries).insert(
          JournalEntriesCompanion.insert(
            id: entryId,
            entryNo: entryNo,
            financialPeriodId: period.id,
            entryDate: entryDate,
            sourceType: Value(sourceType),
            sourceId: Value(sourceId),
            narration: narration,
            totalDebitPaise: totalDebit,
            totalCreditPaise: totalCredit,
            reversalOfEntryId: Value(reversalOfEntryId),
            postedBy: postedByUserId,
            postedAt: now,
          ),
        );

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      await _db.into(_db.journalEntryLines).insert(
            JournalEntryLinesCompanion.insert(
              id: _uuid.v4(),
              journalEntryId: entryId,
              lineNo: i + 1,
              accountId: line.accountId,
              debitPaise: Value(line.debitPaise),
              creditPaise: Value(line.creditPaise),
              description: Value(line.description),
              memberId: Value(line.memberId),
              supplierId: Value(line.supplierId),
            ),
          );
    }

    await _audit.logEvent(
      eventType: 'JOURNAL_POSTED',
      entityType: 'journal_entries',
      entityId: entryId,
      actorUserId: postedByUserId,
      summary: 'Posted journal $entryNo ($totalDebit paise): $narration',
    );

    return entryId;
  }

  Future<String> postJournal({
    required String entryDate,
    required String narration,
    required List<JournalLineInput> lines,
    required String postedByUserId,
    String? sourceType,
    String? sourceId,
  }) async {
    return _db.transaction(() async {
      return postJournalInTx(
        entryDate: entryDate,
        narration: narration,
        lines: lines,
        postedByUserId: postedByUserId,
        sourceType: sourceType,
        sourceId: sourceId,
      );
    });
  }

  Future<AccountingMapping?> getMappingByEvent(String eventCode) async {
    return (_db.select(_db.accountingMappings)
          ..where((m) => m.eventCode.equals(eventCode) & m.isActive.equals(true)))
        .getSingleOrNull();
  }

  Future<String?> postMappedEventInTx({
    required String eventCode,
    required String entryDate,
    required int amountPaise,
    required String narration,
    required String postedByUserId,
    required String sourceType,
    required String sourceId,
    String? debitAccountIdOverride,
    String? creditAccountIdOverride,
    String? memberId,
    String? supplierId,
  }) async {
    if (amountPaise <= 0) return null;
    final mapping = await getMappingByEvent(eventCode);
    if (mapping == null &&
        (debitAccountIdOverride == null || creditAccountIdOverride == null)) {
      return null;
    }

    final debitAcctId = debitAccountIdOverride ?? mapping!.debitAccountId;
    final creditAcctId = creditAccountIdOverride ?? mapping!.creditAccountId;

    return postJournalInTx(
      entryDate: entryDate,
      narration: narration,
      sourceType: sourceType,
      sourceId: sourceId,
      postedByUserId: postedByUserId,
      lines: [
        JournalLineInput(
          accountId: debitAcctId,
          debitPaise: amountPaise,
          description: narration,
          memberId: memberId,
          supplierId: supplierId,
        ),
        JournalLineInput(
          accountId: creditAcctId,
          creditPaise: amountPaise,
          description: narration,
          memberId: memberId,
          supplierId: supplierId,
        ),
      ],
    );
  }

  /// Creates an auditable counter-entry reversing [journalEntryId].
  Future<String> reverseJournalEntry({
    required String journalEntryId,
    required String reversalDate,
    required String reason,
    required String actorUserId,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reversal reason is mandatory.');
    }

    return _db.transaction(() async {
      final original = await (_db.select(_db.journalEntries)
            ..where((j) => j.id.equals(journalEntryId)))
          .getSingleOrNull();
      if (original == null) {
        throw StateError('Journal entry not found.');
      }
      if (original.status == 'REVERSED') {
        throw StateError('Journal ${original.entryNo} is already reversed.');
      }

      final origLines = await (_db.select(_db.journalEntryLines)
            ..where((l) => l.journalEntryId.equals(journalEntryId))
            ..orderBy([(l) => OrderingTerm.asc(l.lineNo)]))
          .get();

      final counterLines = origLines
          .map(
            (l) => JournalLineInput(
              accountId: l.accountId,
              debitPaise: l.creditPaise,
              creditPaise: l.debitPaise,
              description: 'Reversal of ${original.entryNo}: $reason',
              memberId: l.memberId,
              supplierId: l.supplierId,
            ),
          )
          .toList();

      final counterId = await postJournalInTx(
        entryDate: reversalDate,
        narration: 'Reversal of ${original.entryNo}: $reason',
        lines: counterLines,
        postedByUserId: actorUserId,
        sourceType: 'JOURNAL_REVERSAL',
        sourceId: original.id,
        reversalOfEntryId: original.id,
      );

      await (_db.update(_db.journalEntries)
            ..where((j) => j.id.equals(original.id)))
          .write(const JournalEntriesCompanion(status: Value('REVERSED')));

      await _audit.logEvent(
        eventType: 'JOURNAL_REVERSED',
        entityType: 'journal_entries',
        entityId: original.id,
        actorUserId: actorUserId,
        reason: reason,
        summary: 'Reversed ${original.entryNo} via counter-entry $counterId.',
      );

      return counterId;
    });
  }

  /// Resolves the Cash/Bank account for a payment method code.
  Future<CashBankAccount> getCashBankAccountForMethodInTx(
      String paymentMethodCode) async {
    final code = switch (paymentMethodCode.toUpperCase()) {
      'CASH' => 'CASH_MAIN',
      'ONLINE' => 'ONLINE_CLEARING',
      'BANK_TRANSFER' => 'BANK_MAIN',
      'CHEQUE' => 'CHEQUE_CLEARING',
      _ => 'CASH_MAIN',
    };
    return (_db.select(_db.cashBankAccounts)
          ..where((a) => a.code.equals(code)))
        .getSingle();
  }

  /// Records a cash/bank deposit or withdrawal with duplicate prevention and running balance.
  Future<String> postCashBankTransactionInTx({
    required String cashBankAccountId,
    required String transactionType, // DEPOSIT | WITHDRAWAL
    required int amountPaise,
    required String sourceType,
    required String sourceId,
    required String description,
    required String transactionDate,
    required String actorUserId,
    String? referenceNo,
    String? journalEntryId,
  }) async {
    if (amountPaise <= 0) {
      throw ArgumentError('Cash/Bank transaction amount must be positive.');
    }
    if (transactionType != 'DEPOSIT' && transactionType != 'WITHDRAWAL') {
      throw ArgumentError('Invalid transactionType: $transactionType');
    }

    final dup = await (_db.select(_db.cashBankTransactions)
          ..where((t) =>
              t.cashBankAccountId.equals(cashBankAccountId) &
              t.sourceType.equals(sourceType) &
              t.sourceId.equals(sourceId)))
        .getSingleOrNull();
    if (dup != null) {
      throw StateError(
          'Duplicate cash/bank posting for $sourceType:$sourceId.');
    }

    final acct = await (_db.select(_db.cashBankAccounts)
          ..where((a) => a.id.equals(cashBankAccountId)))
        .getSingle();

    final delta = transactionType == 'DEPOSIT' ? amountPaise : -amountPaise;
    final newBalance = acct.currentBalancePaise + delta;

    await (_db.update(_db.cashBankAccounts)
          ..where((a) => a.id.equals(acct.id)))
        .write(CashBankAccountsCompanion(
            currentBalancePaise: Value(newBalance)));

    final txId = _uuid.v4();
    await _db.into(_db.cashBankTransactions).insert(
          CashBankTransactionsCompanion.insert(
            id: txId,
            cashBankAccountId: acct.id,
            transactionType: transactionType,
            amountPaise: amountPaise,
            runningBalancePaise: newBalance,
            sourceType: sourceType,
            sourceId: sourceId,
            referenceNo: Value(referenceNo),
            description: description,
            journalEntryId: Value(journalEntryId),
            transactionDate: transactionDate,
            transactionAt: DateTime.now().toUtc(),
            createdBy: actorUserId,
          ),
        );

    return txId;
  }

  /// Chart of Accounts management (Super Admin)
  Future<String> createAccount({
    required String accountCode,
    required String accountName,
    required String accountGroupId,
    required String actorUserId,
    String? parentAccountId,
    String? description,
  }) async {
    await _requireActiveSuperAdmin(actorUserId);
    final group = await (_db.select(_db.accountGroups)
          ..where((g) => g.id.equals(accountGroupId)))
        .getSingle();
    final id = _uuid.v4();
    await _db.into(_db.chartOfAccounts).insert(
          ChartOfAccountsCompanion.insert(
            id: id,
            accountCode: accountCode.trim(),
            accountName: accountName.trim(),
            accountGroupId: group.id,
            parentAccountId: Value(parentAccountId),
            normalBalance: group.normalBalance,
            isSystemAccount: const Value(false),
            description: Value(description),
            createdAt: DateTime.now().toUtc(),
          ),
        );
    await _audit.logEvent(
      eventType: 'COA_CREATED',
      entityType: 'chart_of_accounts',
      entityId: id,
      actorUserId: actorUserId,
      summary: 'Created COA account $accountCode - $accountName',
    );
    return id;
  }

  Future<void> deleteAccount({
    required String accountId,
    required String actorUserId,
  }) async {
    await _requireActiveSuperAdmin(actorUserId);
    final acct = await (_db.select(_db.chartOfAccounts)
          ..where((a) => a.id.equals(accountId)))
        .getSingle();
    if (acct.isSystemAccount) {
      throw StateError('System accounts cannot be deleted.');
    }

    final usedInJournals = await (_db.select(_db.journalEntryLines)
          ..where((l) => l.accountId.equals(accountId))
          ..limit(1))
        .getSingleOrNull();
    if (usedInJournals != null) {
      throw StateError(
          'Cannot delete account ${acct.accountCode}: used in posted transactions.');
    }

    final usedInMappings = await (_db.select(_db.accountingMappings)
          ..where((m) =>
              m.debitAccountId.equals(accountId) |
              m.creditAccountId.equals(accountId))
          ..limit(1))
        .getSingleOrNull();
    if (usedInMappings != null) {
      throw StateError(
          'Cannot delete account ${acct.accountCode}: referenced in accounting mappings.');
    }

    await (_db.delete(_db.chartOfAccounts)
          ..where((a) => a.id.equals(accountId)))
        .go();
    await _audit.logEvent(
      eventType: 'COA_DELETED',
      entityType: 'chart_of_accounts',
      entityId: accountId,
      actorUserId: actorUserId,
      summary: 'Deleted COA account ${acct.accountCode}',
    );
  }

  /// Financial period closing & Super Admin reopening
  Future<void> closePeriod({
    required String periodId,
    required String actorUserId,
    String? notes,
  }) async {
    await _db.transaction(() async {
      final period = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(periodId)))
          .getSingle();
      if (period.status == 'CLOSED') {
        throw StateError('Period ${period.periodMonth} is already closed.');
      }

      // 1. Verify all posted journals in period balance
      final journals = await (_db.select(_db.journalEntries)
            ..where((j) => j.financialPeriodId.equals(periodId)))
          .get();

      var sumDebit = 0;
      var sumCredit = 0;
      for (final j in journals) {
        if (j.totalDebitPaise != j.totalCreditPaise) {
          throw StateError(
              'Period close blocked: journal ${j.entryNo} is unbalanced.');
        }
        sumDebit += j.totalDebitPaise;
        sumCredit += j.totalCreditPaise;
      }

      // 2. Verify no pending/unposted expenses in this period
      final pendingExpenses = await (_db.select(_db.expenses)
            ..where((e) =>
                e.expenseDate.isBiggerOrEqualValue(period.startDate) &
                e.expenseDate.isSmallerOrEqualValue(period.endDate) &
                e.status.isIn(const ['DRAFT', 'PENDING_APPROVAL'])))
          .get();
      if (pendingExpenses.isNotEmpty) {
        throw StateError(
            'Period close blocked: ${pendingExpenses.length} pending/draft expense(s) exist in ${period.periodMonth}.');
      }

      final now = DateTime.now().toUtc();
      await _db.into(_db.accountPeriodClosures).insert(
            AccountPeriodClosuresCompanion.insert(
              id: _uuid.v4(),
              financialPeriodId: periodId,
              totalJournalsCount: journals.length,
              totalDebitPaise: sumDebit,
              totalCreditPaise: sumCredit,
              closedBy: actorUserId,
              closedAt: now,
              notes: Value(notes),
            ),
          );

      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(periodId)))
          .write(FinancialPeriodsCompanion(
        status: const Value('CLOSED'),
        closedBy: Value(actorUserId),
        closedAt: Value(now),
      ));

      await _audit.logEvent(
        eventType: 'FINANCIAL_PERIOD_CLOSED',
        entityType: 'financial_periods',
        entityId: periodId,
        actorUserId: actorUserId,
        summary:
            'Closed financial period ${period.periodMonth} (${journals.length} journals, $sumDebit paise).',
      );
    });
  }

  Future<void> reopenPeriod({
    required String periodId,
    required String superAdminUserId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reopening a closed period requires a mandatory reason.');
    }
    await _requireActiveSuperAdmin(superAdminUserId);

    await _db.transaction(() async {
      final period = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(periodId)))
          .getSingle();
      if (period.status != 'CLOSED') {
        throw StateError('Only a CLOSED period can be reopened.');
      }

      final now = DateTime.now().toUtc();
      await _db.into(_db.accountPeriodReopenings).insert(
            AccountPeriodReopeningsCompanion.insert(
              id: _uuid.v4(),
              financialPeriodId: periodId,
              reason: reason.trim(),
              reopenedBy: superAdminUserId,
              reopenedAt: now,
            ),
          );

      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(periodId)))
          .write(FinancialPeriodsCompanion(
        status: const Value('REOPENED'),
        reopenedBy: Value(superAdminUserId),
        reopenedAt: Value(now),
        reopenReason: Value(reason.trim()),
      ));

      await _audit.logEvent(
        eventType: 'FINANCIAL_PERIOD_REOPENED',
        entityType: 'financial_periods',
        entityId: periodId,
        actorUserId: superAdminUserId,
        reason: reason.trim(),
        summary: 'Reopened financial period ${period.periodMonth}.',
      );
    });
  }

  /// Configurable tax support (never assumed unless active & applicable)
  Future<String?> recordTaxTransactionInTx({
    required String taxConfigurationId,
    required String sourceType,
    required String sourceId,
    required String transactionDate,
    required int taxableAmountPaise,
    String? journalEntryId,
  }) async {
    final config = await (_db.select(_db.taxConfigurations)
          ..where((t) => t.id.equals(taxConfigurationId)))
        .getSingleOrNull();
    if (config == null || !config.isActive) return null;
    if (transactionDate.compareTo(config.effectiveFromDate) < 0) return null;
    if (config.effectiveToDate != null &&
        transactionDate.compareTo(config.effectiveToDate!) > 0) {
      return null;
    }

    final taxPaise = (taxableAmountPaise * config.rateBps) ~/ 10000;
    final id = _uuid.v4();
    await _db.into(_db.taxTransactions).insert(
          TaxTransactionsCompanion.insert(
            id: id,
            taxConfigurationId: config.id,
            sourceType: sourceType,
            sourceId: sourceId,
            transactionDate: transactionDate,
            taxableAmountPaise: taxableAmountPaise,
            taxAmountPaise: taxPaise,
            journalEntryId: Value(journalEntryId),
            createdAt: DateTime.now().toUtc(),
          ),
        );
    return id;
  }
}
