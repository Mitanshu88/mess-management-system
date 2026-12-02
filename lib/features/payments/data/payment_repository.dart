import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../finance/data/accounting_repository.dart';
import '../../finance/domain/finance_models.dart';
import '../domain/payment_models.dart';

class PaymentRepository {
  PaymentRepository(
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
      throw StateError('Only a Super Admin can authorise this action.');
    }
  }

  Future<PaymentMethod> _getMethodByCode(String code) async {
    final m = await (_db.select(_db.paymentMethods)
          ..where((pm) => pm.code.equals(code) & pm.isActive.equals(true)))
        .getSingleOrNull();
    if (m == null) {
      throw StateError('Payment method $code is missing or inactive.');
    }
    return m;
  }

  /// Core transactional payment posting used by Monthly Bills, Guest Invoices, and Bar Sales.
  /// Must be called inside an active DB transaction.
  Future<String> postPaymentInTx({
    required String payerType, // MEMBER | GUEST | WALK_IN
    String? memberId,
    String? guestVisitId,
    required List<PaymentLineInput> lines,
    required List<({String targetType, String targetId, int amountPaise})>
        allocations,
    required String paymentDate,
    required String receivedByUserId,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError('At least one payment line is required.');
    }
    final totalPaise = lines.fold<int>(0, (s, l) => s + l.amountPaise);
    if (totalPaise <= 0) {
      throw ArgumentError('Total payment amount must be positive.');
    }

    final allocSum = allocations.fold<int>(0, (s, a) => s + a.amountPaise);
    if (allocSum > totalPaise) {
      throw ArgumentError('Allocations ($allocSum) exceed payment ($totalPaise).');
    }

    final paymentId = _uuid.v4();
    final now = DateTime.now().toUtc();
    final receiptNo = await _sequences.nextCode('RCP', defaultPadLength: 6);

    await _db.into(_db.payments).insert(
          PaymentsCompanion.insert(
            id: paymentId,
            receiptNo: receiptNo,
            payerType: payerType,
            memberId: Value(memberId),
            guestVisitId: Value(guestVisitId),
            totalAmountPaise: totalPaise,
            paymentDate: paymentDate,
            receivedBy: receivedByUserId,
            receivedAt: now,
          ),
        );

    for (final line in lines) {
      if (line.amountPaise <= 0) {
        throw ArgumentError('Payment line amount must be positive.');
      }
      final method = await _getMethodByCode(line.paymentMethodCode);
      await _db.into(_db.paymentLines).insert(
            PaymentLinesCompanion.insert(
              id: _uuid.v4(),
              paymentId: paymentId,
              paymentMethodId: method.id,
              amountPaise: line.amountPaise,
              referenceNo: Value(line.referenceNo?.trim()),
            ),
          );
    }

    for (final alloc in allocations) {
      if (alloc.amountPaise <= 0) continue;

      if (alloc.targetType == 'MONTHLY_BILL') {
        final bill = await (_db.select(_db.monthlyBills)
              ..where((b) => b.id.equals(alloc.targetId)))
            .getSingle();
        if (bill.status != 'FINALISED') {
          throw StateError('Can only allocate payment to FINALISED bills.');
        }
        final outstanding = bill.netPayablePaise - bill.paidAmountPaise;
        if (alloc.amountPaise > outstanding) {
          throw ArgumentError(
            'Allocation (${alloc.amountPaise}) exceeds bill ${bill.billNo} outstanding ($outstanding).',
          );
        }
        await (_db.update(_db.monthlyBills)
              ..where((b) => b.id.equals(bill.id)))
            .write(
          MonthlyBillsCompanion(
            paidAmountPaise: Value(bill.paidAmountPaise + alloc.amountPaise),
          ),
        );
      } else if (alloc.targetType == 'GUEST_INVOICE') {
        final inv = await (_db.select(_db.guestInvoices)
              ..where((i) => i.id.equals(alloc.targetId)))
            .getSingle();
        if (inv.status != 'FINALISED') {
          throw StateError('Guest invoice must be FINALISED.');
        }
        final outstanding = inv.totalAmountPaise - inv.paidAmountPaise;
        if (alloc.amountPaise > outstanding) {
          throw ArgumentError(
            'Allocation exceeds guest invoice ${inv.invoiceNo} outstanding.',
          );
        }
        await (_db.update(_db.guestInvoices)
              ..where((i) => i.id.equals(inv.id)))
            .write(
          GuestInvoicesCompanion(
            paidAmountPaise: Value(inv.paidAmountPaise + alloc.amountPaise),
          ),
        );
      }

      await _db.into(_db.paymentAllocations).insert(
            PaymentAllocationsCompanion.insert(
              id: _uuid.v4(),
              paymentId: paymentId,
              targetType: alloc.targetType,
              targetId: alloc.targetId,
              allocatedPaise: alloc.amountPaise,
            ),
          );
    }

    // Credit any unallocated remainder for a MEMBER to member_advances.
    final remainder = totalPaise - allocSum;
    if (remainder > 0 && memberId != null) {
      final newBal = await _creditAdvanceInTx(
        memberId: memberId,
        amountPaise: remainder,
        paymentId: paymentId,
        adjustmentType: 'OVERPAYMENT_CREDIT',
        actorUserId: receivedByUserId,
        now: now,
      );
      await _db.into(_db.paymentAllocations).insert(
            PaymentAllocationsCompanion.insert(
              id: _uuid.v4(),
              paymentId: paymentId,
              targetType: 'MEMBER_ADVANCE',
              targetId: memberId,
              allocatedPaise: remainder,
            ),
          );
      await _audit.logEvent(
        eventType: 'MEMBER_ADVANCE_CREDITED',
        entityType: 'MEMBER_ADVANCE',
        entityId: memberId,
        actorUserId: receivedByUserId,
        summary:
            'Credited $remainder paise overpayment to advance (balance: $newBal).',
        createdAt: now,
      );
    }

    await _db.into(_db.paymentReceipts).insert(
          PaymentReceiptsCompanion.insert(
            id: _uuid.v4(),
            paymentId: paymentId,
            generatedAt: now,
          ),
        );

    await _audit.logEvent(
      eventType: 'PAYMENT_POSTED',
      entityType: 'PAYMENT',
      entityId: paymentId,
      actorUserId: receivedByUserId,
      summary: 'Posted payment $receiptNo ($totalPaise paise, $payerType).',
      createdAt: now,
    );

    // Double-entry & Cash/Bank ledger integration
    final coaAccounts = await _db.select(_db.chartOfAccounts).get();
    if (coaAccounts.isNotEmpty) {
      final coaByCode = {for (final a in coaAccounts) a.accountCode: a.id};
      final journalLines = <JournalLineInput>[];

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final cbAcct = await _accounting
            .getCashBankAccountForMethodInTx(line.paymentMethodCode);
        journalLines.add(
          JournalLineInput(
            accountId: cbAcct.coaAccountId,
            debitPaise: line.amountPaise,
            description: 'Receipt $receiptNo (${line.paymentMethodCode})',
            memberId: memberId,
          ),
        );
        await _accounting.postCashBankTransactionInTx(
          cashBankAccountId: cbAcct.id,
          transactionType: 'DEPOSIT',
          amountPaise: line.amountPaise,
          sourceType: 'PAYMENT',
          sourceId: '${paymentId}_$i',
          referenceNo: line.referenceNo ?? receiptNo,
          description: 'Payment $receiptNo ($payerType)',
          transactionDate: paymentDate,
          actorUserId: receivedByUserId,
        );
      }

      for (final alloc in allocations) {
        if (alloc.amountPaise <= 0) continue;
        final creditCode = switch (alloc.targetType) {
          'GUEST_INVOICE' => '1102',
          'BAR_SALE' => '4003',
          _ => '1101',
        };
        journalLines.add(
          JournalLineInput(
            accountId: coaByCode[creditCode]!,
            creditPaise: alloc.amountPaise,
            description: '$receiptNo -> ${alloc.targetType}',
            memberId: memberId,
          ),
        );
      }

      if (remainder > 0 && memberId != null) {
        journalLines.add(
          JournalLineInput(
            accountId: coaByCode['2101']!,
            creditPaise: remainder,
            description: 'Member advance from $receiptNo',
            memberId: memberId,
          ),
        );
      } else if (remainder > 0) {
        journalLines.add(
          JournalLineInput(
            accountId: coaByCode['4004']!,
            creditPaise: remainder,
            description: 'Unallocated receipt $receiptNo',
          ),
        );
      }

      await _accounting.postJournalInTx(
        entryDate: paymentDate,
        narration: 'Payment receipt $receiptNo ($payerType)',
        lines: journalLines,
        postedByUserId: receivedByUserId,
        sourceType: 'PAYMENT',
        sourceId: paymentId,
      );
    }

    return paymentId;
  }

  Future<int> _creditAdvanceInTx({
    required String memberId,
    required int amountPaise,
    String? paymentId,
    String? monthlyBillId,
    required String adjustmentType,
    required String actorUserId,
    required DateTime now,
  }) async {
    final existing = await (_db.select(_db.memberAdvances)
          ..where((a) => a.memberId.equals(memberId)))
        .getSingleOrNull();
    final newBalance = (existing?.balancePaise ?? 0) + amountPaise;
    if (newBalance < 0) {
      throw StateError('Member advance balance cannot be negative.');
    }

    if (existing == null) {
      await _db.into(_db.memberAdvances).insert(
            MemberAdvancesCompanion.insert(
              id: _uuid.v4(),
              memberId: memberId,
              balancePaise: Value(newBalance),
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.memberAdvances)
            ..where((a) => a.id.equals(existing.id)))
          .write(
        MemberAdvancesCompanion(
          balancePaise: Value(newBalance),
          updatedAt: Value(now),
        ),
      );
    }

    await _db.into(_db.advanceAdjustments).insert(
          AdvanceAdjustmentsCompanion.insert(
            id: _uuid.v4(),
            memberId: memberId,
            adjustmentType: adjustmentType,
            paymentId: Value(paymentId),
            monthlyBillId: Value(monthlyBillId),
            deltaPaise: amountPaise,
            balanceAfterPaise: newBalance,
            createdBy: actorUserId,
            createdAt: now,
          ),
        );

    return newBalance;
  }

  /// Automatically applies available member advance balance to a finalised bill (FIFO).
  Future<int> applyAdvanceToBillInTx({
    required String memberId,
    required String monthlyBillId,
    required int billOutstandingPaise,
    required String actorUserId,
  }) async {
    if (billOutstandingPaise <= 0) return 0;

    final adv = await (_db.select(_db.memberAdvances)
          ..where((a) => a.memberId.equals(memberId)))
        .getSingleOrNull();
    if (adv == null || adv.balancePaise <= 0) return 0;

    final applyPaise = min(adv.balancePaise, billOutstandingPaise);
    final now = DateTime.now().toUtc();

    await _creditAdvanceInTx(
      memberId: memberId,
      amountPaise: -applyPaise,
      monthlyBillId: monthlyBillId,
      adjustmentType: 'AUTO_FIFO_BILL_APPLICATION',
      actorUserId: actorUserId,
      now: now,
    );

    final bill = await (_db.select(_db.monthlyBills)
          ..where((b) => b.id.equals(monthlyBillId)))
        .getSingle();
    await (_db.update(_db.monthlyBills)
          ..where((b) => b.id.equals(monthlyBillId)))
        .write(
      MonthlyBillsCompanion(
        paidAmountPaise: Value(bill.paidAmountPaise + applyPaise),
      ),
    );

    final coaAccounts = await _db.select(_db.chartOfAccounts).get();
    if (coaAccounts.isNotEmpty) {
      await _accounting.postMappedEventInTx(
        eventCode: 'ADVANCE_APPLICATION',
        entryDate: DateUtilities.todayIstIsoDate(),
        amountPaise: applyPaise,
        narration: 'Auto-apply member advance to bill ${bill.billNo}',
        postedByUserId: actorUserId,
        sourceType: 'ADVANCE_APPLICATION',
        sourceId: '${monthlyBillId}_${now.microsecondsSinceEpoch}',
        memberId: memberId,
      );
    }

    return applyPaise;
  }

  /// Posts a member payment, allocating FIFO across oldest unpaid finalised bills if no explicit map is passed.
  Future<String> postMemberPayment({
    required String memberId,
    required List<PaymentLineInput> lines,
    Map<String, int>? specificBillAllocationsPaise,
    String? paymentDate,
    required String receivedByUserId,
  }) async {
    final today = paymentDate ?? DateUtilities.todayIstIsoDate();
    final totalPaise = lines.fold<int>(0, (s, l) => s + l.amountPaise);

    return _db.transaction(() async {
      final allocs =
          <({String targetType, String targetId, int amountPaise})>[];

      if (specificBillAllocationsPaise != null) {
        for (final e in specificBillAllocationsPaise.entries) {
          allocs.add((
            targetType: 'MONTHLY_BILL',
            targetId: e.key,
            amountPaise: e.value,
          ));
        }
      } else {
        // FIFO allocation across oldest unpaid finalised bills.
        final bills = await (_db.select(_db.monthlyBills)
              ..where((b) =>
                  b.memberId.equals(memberId) & b.status.equals('FINALISED'))
              ..orderBy([
                (b) => OrderingTerm.asc(b.dueDate),
                (b) => OrderingTerm.asc(b.createdAt),
              ]))
            .get();

        var remaining = totalPaise;
        for (final bill in bills) {
          if (remaining <= 0) break;
          final due = bill.netPayablePaise - bill.paidAmountPaise;
          if (due <= 0) continue;
          final take = min(due, remaining);
          allocs.add((
            targetType: 'MONTHLY_BILL',
            targetId: bill.id,
            amountPaise: take,
          ));
          remaining -= take;
        }
      }

      return postPaymentInTx(
        payerType: 'MEMBER',
        memberId: memberId,
        lines: lines,
        allocations: allocs,
        paymentDate: today,
        receivedByUserId: receivedByUserId,
      );
    });
  }

  Future<String> postGuestInvoicePayment({
    required String guestInvoiceId,
    required List<PaymentLineInput> lines,
    String? paymentDate,
    required String receivedByUserId,
  }) async {
    final today = paymentDate ?? DateUtilities.todayIstIsoDate();
    final totalPaise = lines.fold<int>(0, (s, l) => s + l.amountPaise);

    return _db.transaction(() async {
      final inv = await (_db.select(_db.guestInvoices)
            ..where((i) => i.id.equals(guestInvoiceId)))
          .getSingle();
      return postPaymentInTx(
        payerType: 'GUEST',
        guestVisitId: inv.guestVisitId,
        lines: lines,
        allocations: [
          (
            targetType: 'GUEST_INVOICE',
            targetId: guestInvoiceId,
            amountPaise: totalPaise,
          ),
        ],
        paymentDate: today,
        receivedByUserId: receivedByUserId,
      );
    });
  }

  Future<void> reversePayment({
    required String paymentId,
    required String reason,
    required String superAdminApproverId,
    required String actorUserId,
  }) async {
    if (reason.trim().isEmpty) throw ArgumentError('Reason is required.');
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(superAdminApproverId);
      final payment = await (_db.select(_db.payments)
            ..where((p) => p.id.equals(paymentId)))
          .getSingleOrNull();
      if (payment == null || payment.status != 'POSTED') {
        throw StateError('Posted payment not found.');
      }

      final approvalId = _uuid.v4();
      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'PAYMENT_REVERSAL',
              sourceType: 'PAYMENT',
              sourceId: paymentId,
              requestedBy: actorUserId,
              requestedAt: now,
              requestReason: reason.trim(),
              status: const Value('APPROVED'),
              decidedBy: Value(superAdminApproverId),
              decidedAt: Value(now),
              decisionReason: Value(reason.trim()),
            ),
          );

      final allocs = await (_db.select(_db.paymentAllocations)
            ..where((a) => a.paymentId.equals(paymentId)))
          .get();

      for (final alloc in allocs) {
        if (alloc.targetType == 'MONTHLY_BILL') {
          final bill = await (_db.select(_db.monthlyBills)
                ..where((b) => b.id.equals(alloc.targetId)))
              .getSingle();
          await (_db.update(_db.monthlyBills)
                ..where((b) => b.id.equals(bill.id)))
              .write(
            MonthlyBillsCompanion(
              paidAmountPaise: Value(
                (bill.paidAmountPaise - alloc.allocatedPaise)
                    .clamp(0, bill.netPayablePaise),
              ),
            ),
          );
        } else if (alloc.targetType == 'GUEST_INVOICE') {
          final inv = await (_db.select(_db.guestInvoices)
                ..where((i) => i.id.equals(alloc.targetId)))
              .getSingle();
          await (_db.update(_db.guestInvoices)
                ..where((i) => i.id.equals(inv.id)))
              .write(
            GuestInvoicesCompanion(
              paidAmountPaise: Value(
                (inv.paidAmountPaise - alloc.allocatedPaise)
                    .clamp(0, inv.totalAmountPaise),
              ),
            ),
          );
        } else if (alloc.targetType == 'MEMBER_ADVANCE' &&
            payment.memberId != null) {
          await _creditAdvanceInTx(
            memberId: payment.memberId!,
            amountPaise: -alloc.allocatedPaise,
            paymentId: paymentId,
            adjustmentType: 'REVERSAL',
            actorUserId: actorUserId,
            now: now,
          );
        }
      }

      await (_db.update(_db.payments)..where((p) => p.id.equals(paymentId)))
          .write(const PaymentsCompanion(status: Value('REVERSED')));

      await _db.into(_db.paymentReversals).insert(
            PaymentReversalsCompanion.insert(
              id: _uuid.v4(),
              paymentId: paymentId,
              reason: reason.trim(),
              approvalRequestId: approvalId,
              reversedBy: actorUserId,
              reversedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'PAYMENT_REVERSED',
        entityType: 'PAYMENT',
        entityId: paymentId,
        actorUserId: actorUserId,
        summary: 'Reversed payment ${payment.receiptNo}.',
        reason: reason.trim(),
        createdAt: now,
      );

      final coaAccounts = await _db.select(_db.chartOfAccounts).get();
      if (coaAccounts.isNotEmpty) {
        final payLines = await (_db.select(_db.paymentLines)
              ..where((l) => l.paymentId.equals(paymentId)))
            .get();
        final allMethods = await _db.select(_db.paymentMethods).get();
        final methodMap = {for (final m in allMethods) m.id: m.code};

        for (var i = 0; i < payLines.length; i++) {
          final pl = payLines[i];
          final mCode = methodMap[pl.paymentMethodId] ?? 'CASH';
          final cbAcct =
              await _accounting.getCashBankAccountForMethodInTx(mCode);
          await _accounting.postCashBankTransactionInTx(
            cashBankAccountId: cbAcct.id,
            transactionType: 'WITHDRAWAL',
            amountPaise: pl.amountPaise,
            sourceType: 'PAYMENT_REVERSAL',
            sourceId: '${paymentId}_$i',
            referenceNo: payment.receiptNo,
            description: 'Reversal of payment ${payment.receiptNo}: $reason',
            transactionDate: DateUtilities.todayIstIsoDate(),
            actorUserId: actorUserId,
          );
        }

        final origJournal = await (_db.select(_db.journalEntries)
              ..where((j) =>
                  j.sourceType.equals('PAYMENT') &
                  j.sourceId.equals(paymentId) &
                  j.status.equals('POSTED')))
            .getSingleOrNull();
        if (origJournal != null) {
          final origLines = await (_db.select(_db.journalEntryLines)
                ..where((l) => l.journalEntryId.equals(origJournal.id))
                ..orderBy([(l) => OrderingTerm.asc(l.lineNo)]))
              .get();
          await _accounting.postJournalInTx(
            entryDate: DateUtilities.todayIstIsoDate(),
            narration: 'Reversal of ${origJournal.entryNo}: $reason',
            sourceType: 'JOURNAL_REVERSAL',
            sourceId: origJournal.id,
            reversalOfEntryId: origJournal.id,
            postedByUserId: actorUserId,
            lines: origLines
                .map(
                  (l) => JournalLineInput(
                    accountId: l.accountId,
                    debitPaise: l.creditPaise,
                    creditPaise: l.debitPaise,
                    description: 'Reversal of ${origJournal.entryNo}',
                    memberId: l.memberId,
                    supplierId: l.supplierId,
                  ),
                )
                .toList(),
          );
          await (_db.update(_db.journalEntries)
                ..where((j) => j.id.equals(origJournal.id)))
              .write(const JournalEntriesCompanion(status: Value('REVERSED')));
        }
      }
    });
  }

  Future<String> issueRefund({
    required String payerType,
    String? memberId,
    String? guestVisitId,
    String? guestInvoiceId,
    String? sourcePaymentId,
    required String paymentMethodCode,
    required int amountPaise,
    required String reason,
    required String superAdminApproverId,
    required String actorUserId,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Refund amount must be positive.');
    if (reason.trim().isEmpty) throw ArgumentError('Refund reason is required.');

    final refundId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _requireActiveSuperAdmin(superAdminApproverId);
      final method = await _getMethodByCode(paymentMethodCode);

      if (sourcePaymentId != null) {
        final payment = await (_db.select(_db.payments)
              ..where((p) => p.id.equals(sourcePaymentId)))
            .getSingleOrNull();
        if (payment == null || payment.status != 'POSTED') {
          throw StateError('Source payment is invalid or reversed.');
        }
        final remaining = payment.totalAmountPaise - payment.refundedAmountPaise;
        if (amountPaise > remaining) {
          throw ArgumentError(
            'Refund ($amountPaise) exceeds refundable balance ($remaining).',
          );
        }
        await (_db.update(_db.payments)
              ..where((p) => p.id.equals(sourcePaymentId)))
            .write(
          PaymentsCompanion(
            refundedAmountPaise: Value(payment.refundedAmountPaise + amountPaise),
          ),
        );
      } else if (memberId != null) {
        await _creditAdvanceInTx(
          memberId: memberId,
          amountPaise: -amountPaise,
          adjustmentType: 'REFUND',
          actorUserId: actorUserId,
          now: now,
        );
      }

      if (guestInvoiceId != null) {
        final inv = await (_db.select(_db.guestInvoices)
              ..where((i) => i.id.equals(guestInvoiceId)))
            .getSingle();
        await (_db.update(_db.guestInvoices)
              ..where((i) => i.id.equals(guestInvoiceId)))
            .write(
          GuestInvoicesCompanion(
            refundedAmountPaise: Value(inv.refundedAmountPaise + amountPaise),
          ),
        );
      }

      final approvalId = _uuid.v4();
      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'PAYMENT_REFUND',
              sourceType: 'PAYMENT_REFUND',
              sourceId: refundId,
              requestedBy: actorUserId,
              requestedAt: now,
              requestReason: reason.trim(),
              status: const Value('APPROVED'),
              decidedBy: Value(superAdminApproverId),
              decidedAt: Value(now),
              decisionReason: Value(reason.trim()),
            ),
          );

      final refundNo = await _sequences.nextCode('REF', defaultPadLength: 6);
      await _db.into(_db.paymentRefunds).insert(
            PaymentRefundsCompanion.insert(
              id: refundId,
              refundNo: refundNo,
              payerType: payerType,
              memberId: Value(memberId),
              guestVisitId: Value(guestVisitId),
              guestInvoiceId: Value(guestInvoiceId),
              sourcePaymentId: Value(sourcePaymentId),
              paymentMethodId: method.id,
              amountPaise: amountPaise,
              reason: reason.trim(),
              approvalRequestId: approvalId,
              refundedBy: actorUserId,
              refundedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'PAYMENT_REFUNDED',
        entityType: 'PAYMENT_REFUND',
        entityId: refundId,
        actorUserId: actorUserId,
        summary: 'Issued refund $refundNo ($amountPaise paise).',
        reason: reason.trim(),
        createdAt: now,
      );

      final coaAccounts = await _db.select(_db.chartOfAccounts).get();
      if (coaAccounts.isNotEmpty) {
        final coaByCode = {for (final a in coaAccounts) a.accountCode: a.id};
        final cbAcct =
            await _accounting.getCashBankAccountForMethodInTx(paymentMethodCode);
        final today = DateUtilities.todayIstIsoDate();
        final debitCode = payerType == 'GUEST' ? '1102' : '2101';

        final jId = await _accounting.postJournalInTx(
          entryDate: today,
          narration: 'Refund $refundNo: $reason',
          sourceType: 'PAYMENT_REFUND',
          sourceId: refundId,
          postedByUserId: actorUserId,
          lines: [
            JournalLineInput(
              accountId: coaByCode[debitCode]!,
              debitPaise: amountPaise,
              description: 'Refund $refundNo',
              memberId: memberId,
            ),
            JournalLineInput(
              accountId: cbAcct.coaAccountId,
              creditPaise: amountPaise,
              description: 'Refund paid via ${cbAcct.name}',
              memberId: memberId,
            ),
          ],
        );

        await _accounting.postCashBankTransactionInTx(
          cashBankAccountId: cbAcct.id,
          transactionType: 'WITHDRAWAL',
          amountPaise: amountPaise,
          sourceType: 'PAYMENT_REFUND',
          sourceId: refundId,
          referenceNo: refundNo,
          description: 'Refund $refundNo: $reason',
          journalEntryId: jId,
          transactionDate: today,
          actorUserId: actorUserId,
        );
      }
    });

    return refundId;
  }

  Future<int> recordReceiptReprint(String paymentId) async {
    final now = DateTime.now().toUtc();
    final existing = await (_db.select(_db.paymentReceipts)
          ..where((r) => r.paymentId.equals(paymentId)))
        .getSingle();
    final nextCount = existing.printCount + 1;
    await (_db.update(_db.paymentReceipts)
          ..where((r) => r.id.equals(existing.id)))
        .write(
      PaymentReceiptsCompanion(
        printCount: Value(nextCount),
        lastPrintedAt: Value(now),
      ),
    );
    return nextCount;
  }

  Future<int> getMemberAdvanceBalance(String memberId) async {
    final row = await (_db.select(_db.memberAdvances)
          ..where((a) => a.memberId.equals(memberId)))
        .getSingleOrNull();
    return row?.balancePaise ?? 0;
  }

  Future<List<PaymentSummaryView>> listPayments() async {
    final rows = await (_db.select(_db.payments)
          ..orderBy([(p) => OrderingTerm.desc(p.receivedAt)]))
        .get();
    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m.fullName};
    final receipts = await _db.select(_db.paymentReceipts).get();
    final recMap = {for (final r in receipts) r.paymentId: r.printCount};

    return rows.map((p) {
      return PaymentSummaryView(
        id: p.id,
        receiptNo: p.receiptNo,
        payerType: p.payerType,
        memberId: p.memberId,
        memberName: p.memberId != null ? memberMap[p.memberId] : null,
        guestVisitId: p.guestVisitId,
        totalAmountPaise: p.totalAmountPaise,
        refundedAmountPaise: p.refundedAmountPaise,
        paymentDate: p.paymentDate,
        status: p.status,
        printCount: recMap[p.id] ?? 1,
        receivedAt: p.receivedAt,
      );
    }).toList();
  }
}
