import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../domain/finance_models.dart';
import 'accounting_repository.dart';

class BankStatementItemInput {
  const BankStatementItemInput({
    required this.statementDate,
    required this.description,
    required this.amountPaise,
    required this.direction, // DEPOSIT | WITHDRAWAL
    this.reference,
    this.matchedCashBankTransactionId,
  });

  final String statementDate;
  final String description;
  final int amountPaise;
  final String direction;
  final String? reference;
  final String? matchedCashBankTransactionId;
}

class FinanceOperationsRepository {
  FinanceOperationsRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
    AccountingRepository? accountingRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _accounting = accountingRepository ?? AccountingRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;
  final AccountingRepository _accounting;

  static const _uuid = Uuid();

  Future<bool> _isSuperAdmin(String userId) async {
    final user = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null || user.accountStatus != 'ACTIVE') return false;
    final superRole = await (_db.select(_db.userRoles)
          ..where((r) => r.roleCode.equals('SUPER_ADMIN')))
        .getSingle();
    return user.roleId == superRole.id;
  }

  // ---------------------------------------------------------------------------
  // Expense Management
  // ---------------------------------------------------------------------------

  Future<String> createExpense({
    required String expenseCategoryId,
    required String expenseDate,
    required String vendorName,
    required String description,
    required int amountPaise,
    required String createdByUserId,
    int taxAmountPaise = 0,
    String? attachmentPath,
    String? attachmentName,
    bool submitForApproval = false,
  }) async {
    if (amountPaise <= 0) {
      throw ArgumentError('Expense amount must be positive.');
    }
    if (taxAmountPaise < 0) {
      throw ArgumentError('Tax amount cannot be negative.');
    }

    return _db.transaction(() async {
      final id = _uuid.v4();
      final expenseNo = await _sequences.nextCode('EXP', defaultPadLength: 6);
      final now = DateTime.now().toUtc();
      final total = amountPaise + taxAmountPaise;
      final status = submitForApproval ? 'PENDING_APPROVAL' : 'DRAFT';

      await _db.into(_db.expenses).insert(
            ExpensesCompanion.insert(
              id: id,
              expenseNo: expenseNo,
              expenseCategoryId: expenseCategoryId,
              expenseDate: expenseDate,
              vendorName: vendorName.trim(),
              description: description.trim(),
              amountPaise: amountPaise,
              taxAmountPaise: Value(taxAmountPaise),
              totalAmountPaise: total,
              attachmentPath: Value(attachmentPath),
              attachmentName: Value(attachmentName),
              status: Value(status),
              createdBy: createdByUserId,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'EXPENSE_CREATED',
        entityType: 'expenses',
        entityId: id,
        actorUserId: createdByUserId,
        summary: 'Created expense $expenseNo ($total paise, $status).',
      );

      return id;
    });
  }

  Future<void> updateDraftExpense({
    required String expenseId,
    required String vendorName,
    required String description,
    required int amountPaise,
    required String actorUserId,
    int taxAmountPaise = 0,
    String? attachmentPath,
    String? attachmentName,
  }) async {
    if (amountPaise <= 0) {
      throw ArgumentError('Expense amount must be positive.');
    }
    await _db.transaction(() async {
      final exp = await (_db.select(_db.expenses)
            ..where((e) => e.id.equals(expenseId)))
          .getSingle();
      if (exp.status != 'DRAFT') {
        throw StateError('Only DRAFT expenses can be edited.');
      }

      await (_db.update(_db.expenses)..where((e) => e.id.equals(expenseId)))
          .write(ExpensesCompanion(
        vendorName: Value(vendorName.trim()),
        description: Value(description.trim()),
        amountPaise: Value(amountPaise),
        taxAmountPaise: Value(taxAmountPaise),
        totalAmountPaise: Value(amountPaise + taxAmountPaise),
        attachmentPath: Value(attachmentPath ?? exp.attachmentPath),
        attachmentName: Value(attachmentName ?? exp.attachmentName),
        updatedAt: Value(DateTime.now().toUtc()),
      ));

      await _audit.logEvent(
        eventType: 'EXPENSE_UPDATED',
        entityType: 'expenses',
        entityId: expenseId,
        actorUserId: actorUserId,
        summary: 'Updated draft expense ${exp.expenseNo}.',
      );
    });
  }

  Future<void> decideExpense({
    required String expenseId,
    required bool approve,
    required String decidedByUserId,
    String? reason,
  }) async {
    await _db.transaction(() async {
      final exp = await (_db.select(_db.expenses)
            ..where((e) => e.id.equals(expenseId)))
          .getSingle();
      if (exp.status != 'DRAFT' && exp.status != 'PENDING_APPROVAL') {
        throw StateError('Expense ${exp.expenseNo} cannot be decided in ${exp.status}.');
      }

      final cat = await (_db.select(_db.expenseCategories)
            ..where((c) => c.id.equals(exp.expenseCategoryId)))
          .getSingle();
      final isSuper = await _isSuperAdmin(decidedByUserId);

      if (approve && exp.totalAmountPaise > cat.approvalThresholdPaise && !isSuper) {
        throw StateError(
            'Expense ${exp.expenseNo} exceeds threshold (${cat.approvalThresholdPaise} paise) and requires Super Admin approval.');
      }
      if (approve && exp.createdBy == decidedByUserId && !isSuper) {
        throw StateError('Maker-checker: creator cannot approve own expense.');
      }

      final isOverride =
          approve && (exp.totalAmountPaise > cat.approvalThresholdPaise || exp.createdBy == decidedByUserId);
      if (isOverride && (reason == null || reason.trim().isEmpty)) {
        throw ArgumentError('Override approval requires a mandatory reason.');
      }

      final now = DateTime.now().toUtc();
      final decision = !approve
          ? 'REJECTED'
          : (isOverride ? 'OVERRIDE_APPROVED' : 'APPROVED');

      await _db.into(_db.expenseApprovals).insert(
            ExpenseApprovalsCompanion.insert(
              id: _uuid.v4(),
              expenseId: exp.id,
              decision: decision,
              isOverride: Value(isOverride),
              reason: Value(reason?.trim()),
              decidedBy: decidedByUserId,
              decidedAt: now,
            ),
          );

      String? journalId;
      if (approve) {
        final payablesAcct = await (_db.select(_db.chartOfAccounts)
              ..where((a) => a.accountCode.equals('2001')))
            .getSingle();
        journalId = await _accounting.postJournalInTx(
          entryDate: exp.expenseDate,
          narration: 'Expense accrual ${exp.expenseNo}: ${exp.vendorName}',
          sourceType: 'EXPENSE_ACCRUAL',
          sourceId: exp.id,
          postedByUserId: decidedByUserId,
          lines: [
            JournalLineInput(
              accountId: cat.expenseAccountId,
              debitPaise: exp.totalAmountPaise,
              description: exp.description,
            ),
            JournalLineInput(
              accountId: payablesAcct.id,
              creditPaise: exp.totalAmountPaise,
              description: 'Payable for ${exp.expenseNo}',
            ),
          ],
        );
      }

      await (_db.update(_db.expenses)..where((e) => e.id.equals(exp.id))).write(
        ExpensesCompanion(
          status: Value(approve ? 'APPROVED' : 'REJECTED'),
          journalEntryId: Value(journalId),
          updatedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: approve ? 'EXPENSE_APPROVED' : 'EXPENSE_REJECTED',
        entityType: 'expenses',
        entityId: exp.id,
        actorUserId: decidedByUserId,
        reason: reason?.trim(),
        summary: '$decision expense ${exp.expenseNo} (${exp.totalAmountPaise} paise).',
      );
    });
  }

  Future<String> payExpense({
    required String expenseId,
    required String cashBankAccountId,
    required String paymentMethodCode,
    required String paymentDate,
    required String paidByUserId,
    String? referenceNo,
  }) async {
    return _db.transaction(() async {
      final exp = await (_db.select(_db.expenses)
            ..where((e) => e.id.equals(expenseId)))
          .getSingle();
      if (exp.status != 'APPROVED') {
        throw StateError('Only APPROVED expenses can be paid.');
      }

      final cbAcct = await (_db.select(_db.cashBankAccounts)
            ..where((a) => a.id.equals(cashBankAccountId)))
          .getSingle();
      final payablesAcct = await (_db.select(_db.chartOfAccounts)
            ..where((a) => a.accountCode.equals('2001')))
          .getSingle();

      final expPayId = _uuid.v4();
      final now = DateTime.now().toUtc();

      final journalId = await _accounting.postJournalInTx(
        entryDate: paymentDate,
        narration: 'Expense payment ${exp.expenseNo} to ${exp.vendorName}',
        sourceType: 'EXPENSE_PAYMENT',
        sourceId: expPayId,
        postedByUserId: paidByUserId,
        lines: [
          JournalLineInput(
            accountId: payablesAcct.id,
            debitPaise: exp.totalAmountPaise,
            description: 'Settle ${exp.expenseNo}',
          ),
          JournalLineInput(
            accountId: cbAcct.coaAccountId,
            creditPaise: exp.totalAmountPaise,
            description: 'Paid via ${cbAcct.name}',
          ),
        ],
      );

      await _db.into(_db.expensePayments).insert(
            ExpensePaymentsCompanion.insert(
              id: expPayId,
              expenseId: exp.id,
              cashBankAccountId: cbAcct.id,
              paymentMethodCode: paymentMethodCode,
              paymentDate: paymentDate,
              amountPaise: exp.totalAmountPaise,
              referenceNo: Value(referenceNo),
              journalEntryId: Value(journalId),
              paidBy: paidByUserId,
              paidAt: now,
            ),
          );

      await _accounting.postCashBankTransactionInTx(
        cashBankAccountId: cbAcct.id,
        transactionType: 'WITHDRAWAL',
        amountPaise: exp.totalAmountPaise,
        sourceType: 'EXPENSE_PAYMENT',
        sourceId: expPayId,
        referenceNo: referenceNo,
        description: 'Expense ${exp.expenseNo}: ${exp.vendorName}',
        journalEntryId: journalId,
        transactionDate: paymentDate,
        actorUserId: paidByUserId,
      );

      await (_db.update(_db.expenses)..where((e) => e.id.equals(exp.id))).write(
        ExpensesCompanion(
          status: const Value('PAID'),
          updatedAt: Value(now),
        ),
      );

      return expPayId;
    });
  }

  // ---------------------------------------------------------------------------
  // Daily Cash & Monthly Bank Reconciliation
  // ---------------------------------------------------------------------------

  Future<String> reconcileDailyCash({
    required String cashBankAccountId,
    required String reconciliationDate,
    required int actualCountedPaise,
    required String reconciledByUserId,
    String? adjustmentReason,
    bool postAdjustmentJournal = false,
  }) async {
    return _db.transaction(() async {
      final acct = await (_db.select(_db.cashBankAccounts)
            ..where((a) => a.id.equals(cashBankAccountId)))
          .getSingle();
      if (acct.accountType != 'CASH') {
        throw ArgumentError('Daily cash reconciliation requires a CASH account.');
      }

      final allTx = await (_db.select(_db.cashBankTransactions)
            ..where((t) => t.cashBankAccountId.equals(acct.id)))
          .get();

      var opening = acct.openingBalancePaise;
      var receipts = 0;
      var payments = 0;
      for (final tx in allTx) {
        if (tx.transactionDate.compareTo(reconciliationDate) < 0) {
          opening += tx.transactionType == 'DEPOSIT'
              ? tx.amountPaise
              : -tx.amountPaise;
        } else if (tx.transactionDate == reconciliationDate) {
          if (tx.transactionType == 'DEPOSIT') {
            receipts += tx.amountPaise;
          } else {
            payments += tx.amountPaise;
          }
        }
      }

      final expected = opening + receipts - payments;
      final variance = actualCountedPaise - expected;

      if (variance != 0 &&
          (adjustmentReason == null || adjustmentReason.trim().isEmpty)) {
        throw ArgumentError(
            'A reason is required when cash variance ($variance paise) exists.');
      }

      final reconId = _uuid.v4();
      final status = variance == 0
          ? 'MATCHED'
          : (postAdjustmentJournal ? 'ADJUSTED' : 'DISCREPANCY');

      await _db.into(_db.cashReconciliations).insert(
            CashReconciliationsCompanion.insert(
              id: reconId,
              cashBankAccountId: acct.id,
              reconciliationDate: reconciliationDate,
              openingCashPaise: opening,
              cashReceiptsPaise: receipts,
              cashPaymentsPaise: payments,
              expectedClosingPaise: expected,
              actualCountedPaise: actualCountedPaise,
              variancePaise: variance,
              adjustmentReason: Value(adjustmentReason?.trim()),
              status: status,
              reconciledBy: reconciledByUserId,
              reconciledAt: DateTime.now().toUtc(),
            ),
          );

      if (variance != 0 && postAdjustmentJournal) {
        final varianceAcct = await (_db.select(_db.chartOfAccounts)
              ..where((a) => a.accountCode.equals('5007')))
            .getSingle();
        final absVar = variance.abs();
        final isSurplus = variance > 0;
        final jId = await _accounting.postJournalInTx(
          entryDate: reconciliationDate,
          narration: 'Cash reconciliation variance: $adjustmentReason',
          sourceType: 'CASH_RECONCILIATION',
          sourceId: reconId,
          postedByUserId: reconciledByUserId,
          lines: [
            JournalLineInput(
              accountId: isSurplus ? acct.coaAccountId : varianceAcct.id,
              debitPaise: absVar,
              description: adjustmentReason,
            ),
            JournalLineInput(
              accountId: isSurplus ? varianceAcct.id : acct.coaAccountId,
              creditPaise: absVar,
              description: adjustmentReason,
            ),
          ],
        );

        await _accounting.postCashBankTransactionInTx(
          cashBankAccountId: acct.id,
          transactionType: isSurplus ? 'DEPOSIT' : 'WITHDRAWAL',
          amountPaise: absVar,
          sourceType: 'CASH_RECONCILIATION',
          sourceId: reconId,
          description: 'Cash reconciliation adjustment: $adjustmentReason',
          journalEntryId: jId,
          transactionDate: reconciliationDate,
          actorUserId: reconciledByUserId,
        );
      }

      await _audit.logEvent(
        eventType: 'CASH_RECONCILED',
        entityType: 'cash_reconciliations',
        entityId: reconId,
        actorUserId: reconciledByUserId,
        reason: adjustmentReason,
        summary:
            'Cash reconciliation $reconciliationDate: expected=$expected, actual=$actualCountedPaise, variance=$variance.',
      );

      return reconId;
    });
  }

  Future<String> createBankReconciliation({
    required String cashBankAccountId,
    required String periodMonth,
    required String statementDate,
    required int statementClosingBalancePaise,
    required List<BankStatementItemInput> statementItems,
    required String reconciledByUserId,
    String? adjustmentReason,
  }) async {
    return _db.transaction(() async {
      final acct = await (_db.select(_db.cashBankAccounts)
            ..where((a) => a.id.equals(cashBankAccountId)))
          .getSingle();
      if (acct.accountType == 'CASH') {
        throw ArgumentError('Use cash reconciliation for CASH accounts.');
      }

      final txList = await (_db.select(_db.cashBankTransactions)
            ..where((t) =>
                t.cashBankAccountId.equals(acct.id) &
                t.transactionDate.isSmallerOrEqualValue(statementDate)))
          .get();

      var bookClosing = acct.openingBalancePaise;
      for (final tx in txList) {
        bookClosing += tx.transactionType == 'DEPOSIT'
            ? tx.amountPaise
            : -tx.amountPaise;
      }

      final diff = statementClosingBalancePaise - bookClosing;
      if (diff != 0 &&
          (adjustmentReason == null || adjustmentReason.trim().isEmpty)) {
        throw ArgumentError(
            'Adjustment reason is required when bank statement differs from book ($diff paise).');
      }

      final reconId = _uuid.v4();
      final matchedTxIds = <String>{};

      await _db.into(_db.bankReconciliations).insert(
            BankReconciliationsCompanion.insert(
              id: reconId,
              cashBankAccountId: acct.id,
              periodMonth: periodMonth,
              statementDate: statementDate,
              statementClosingBalancePaise: statementClosingBalancePaise,
              bookClosingBalancePaise: bookClosing,
              differencePaise: diff,
              status: Value(diff == 0 ? 'RECONCILED' : 'DRAFT'),
              adjustmentReason: Value(adjustmentReason?.trim()),
              reconciledBy: reconciledByUserId,
              reconciledAt: DateTime.now().toUtc(),
            ),
          );

      for (final item in statementItems) {
        final isMatched = item.matchedCashBankTransactionId != null;
        if (isMatched) {
          matchedTxIds.add(item.matchedCashBankTransactionId!);
        }
        await _db.into(_db.bankReconciliationItems).insert(
              BankReconciliationItemsCompanion.insert(
                id: _uuid.v4(),
                bankReconciliationId: reconId,
                cashBankTransactionId: Value(item.matchedCashBankTransactionId),
                statementDate: item.statementDate,
                statementDescription: item.description,
                statementReference: Value(item.reference),
                statementAmountPaise: item.amountPaise,
                direction: item.direction,
                matchStatus:
                    isMatched ? 'MATCHED' : 'UNMATCHED_STATEMENT',
              ),
            );
      }

      // Record unmatched book transactions in this period
      for (final tx in txList) {
        if (tx.transactionDate.startsWith(periodMonth) &&
            !matchedTxIds.contains(tx.id)) {
          await _db.into(_db.bankReconciliationItems).insert(
                BankReconciliationItemsCompanion.insert(
                  id: _uuid.v4(),
                  bankReconciliationId: reconId,
                  cashBankTransactionId: Value(tx.id),
                  statementDate: tx.transactionDate,
                  statementDescription: tx.description,
                  statementReference: Value(tx.referenceNo),
                  statementAmountPaise: tx.amountPaise,
                  direction: tx.transactionType,
                  matchStatus: 'UNMATCHED_BOOK',
                ),
              );
        }
      }

      await _audit.logEvent(
        eventType: 'BANK_RECONCILED',
        entityType: 'bank_reconciliations',
        entityId: reconId,
        actorUserId: reconciledByUserId,
        reason: adjustmentReason,
        summary:
            'Bank reconciliation $periodMonth for ${acct.name}: stmt=$statementClosingBalancePaise, book=$bookClosing, diff=$diff.',
      );

      return reconId;
    });
  }
}
