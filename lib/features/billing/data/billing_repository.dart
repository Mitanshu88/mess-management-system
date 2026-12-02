import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../finance/data/accounting_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../domain/billing_models.dart';

class BillingRepository {
  BillingRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
    PaymentRepository? paymentRepository,
    AccountingRepository? accountingRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _payments = paymentRepository ?? PaymentRepository(_db),
        _accounting = accountingRepository ?? AccountingRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;
  final PaymentRepository _payments;
  final AccountingRepository _accounting;

  static const _uuid = Uuid();

  Future<List<String>> generateDraftBillsForMonth({
    required String periodMonth, // YYYY-MM
    required String actorUserId,
  }) async {
    final parts = periodMonth.split('-');
    if (parts.length != 2) {
      throw ArgumentError('periodMonth must be YYYY-MM.');
    }
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final monthStart = '$periodMonth-01';
    final monthEnd = '$periodMonth-${daysInMonth.toString().padLeft(2, '0')}';

    final now = DateTime.now().toUtc();
    final createdBillIds = <String>[];

    await _db.transaction(() async {
      var period = await (_db.select(_db.billingPeriods)
            ..where((p) => p.periodMonth.equals(periodMonth)))
          .getSingleOrNull();
      if (period == null) {
        final pid = _uuid.v4();
        await _db.into(_db.billingPeriods).insert(
              BillingPeriodsCompanion.insert(
                id: pid,
                periodMonth: periodMonth,
              ),
            );
        period = await (_db.select(_db.billingPeriods)
              ..where((p) => p.id.equals(pid)))
            .getSingle();
      }
      if (period.status == 'CLOSED') {
        throw StateError('Billing period $periodMonth is closed.');
      }

      final policy = await (_db.select(_db.billingPolicies)
            ..orderBy([(p) => OrderingTerm.desc(p.effectiveFromDate)])
            ..limit(1))
          .getSingle();
      final dueDate =
          '$periodMonth-${policy.dueDayOfMonth.toString().padLeft(2, '0')}';

      final existingBills = await (_db.select(_db.monthlyBills)
            ..where((b) =>
                b.billingPeriodId.equals(period!.id) &
                b.status.equals('REVERSED').not()))
          .get();
      final alreadyBilledMemberIds =
          existingBills.map((b) => b.memberId).toSet();

      final existingLines = await (_db.select(_db.monthlyBillLines)
            ..where((l) => l.isReversed.equals(false)))
          .get();
      final billedSources = existingLines
          .where((l) => l.sourceType != null && l.sourceId != null)
          .map((l) => '${l.sourceType}:${l.sourceId}')
          .toSet();

      final members = await _db.select(_db.members).get();
      final categories = await _db.select(_db.memberCategories).get();
      final catMap = {for (final c in categories) c.id: c};
      final sessions = await _db.select(_db.mealSessions).get();
      final sessionMap = {for (final s in sessions) s.id: s};
      final mealTypes = await _db.select(_db.mealTypes).get();
      final mealMap = {for (final m in mealTypes) m.id: m.name};

      for (final member in members) {
        if (alreadyBilledMemberIds.contains(member.id)) continue;
        if (member.joiningDate.compareTo(monthEnd) > 0) continue;
        if (member.status == 'INACTIVE' &&
            member.deactivatedDate != null &&
            member.deactivatedDate!.compareTo(monthStart) < 0) {
          continue;
        }

        // Pro-rata calculation using actual calendar days in month.
        final activeStart = member.joiningDate.compareTo(monthStart) > 0
            ? member.joiningDate
            : monthStart;
        final activeEnd = (member.deactivatedDate != null &&
                member.deactivatedDate!.compareTo(monthEnd) < 0)
            ? member.deactivatedDate!
            : monthEnd;

        final startDt = DateTime.parse(activeStart);
        final endDt = DateTime.parse(activeEnd);
        final activeDays =
            endDt.isBefore(startDt) ? 0 : endDt.difference(startDt).inDays + 1;

        final cat = catMap[member.currentCategoryId]!;
        final fixedPaise = policy.proRataEnabled
            ? (cat.fixedMonthlyChargePaise * activeDays) ~/ daysInMonth
            : cat.fixedMonthlyChargePaise;

        final linesToInsert = <MonthlyBillLinesCompanion>[];
        final billId = _uuid.v4();
        var totalCharges = 0;

        if (fixedPaise > 0) {
          totalCharges += fixedPaise;
          linesToInsert.add(
            MonthlyBillLinesCompanion.insert(
              id: _uuid.v4(),
              monthlyBillId: billId,
              lineType: 'FIXED',
              description:
                  'Monthly Fixed Charge ($activeDays/$daysInMonth days)',
              quantityScaled: activeDays * 10000,
              unitRatePaise: cat.fixedMonthlyChargePaise,
              amountPaise: fixedPaise,
              sourceType: const Value('FIXED_CHARGE'),
              sourceId: Value('${period.id}:${member.id}'),
            ),
          );
        }

        // Member meal attendance charges (historical rate on attendance date).
        final memberAtts = await (_db.select(_db.memberMealAttendance)
              ..where((a) =>
                  a.memberId.equals(member.id) & a.status.equals('VALID')))
            .get();
        for (final att in memberAtts) {
          final sess = sessionMap[att.mealSessionId];
          if (sess == null) continue;
          if (sess.sessionDate.compareTo(monthStart) < 0 ||
              sess.sessionDate.compareTo(monthEnd) > 0) {
            continue;
          }
          if (billedSources.contains('MEMBER_ATTENDANCE:${att.id}')) continue;

          totalCharges += att.appliedRatePaise;
          linesToInsert.add(
            MonthlyBillLinesCompanion.insert(
              id: _uuid.v4(),
              monthlyBillId: billId,
              lineType: 'MEAL',
              description:
                  '${mealMap[sess.mealTypeId] ?? 'Meal'} (${sess.sessionDate})',
              quantityScaled: 10000,
              unitRatePaise: att.appliedRatePaise,
              amountPaise: att.appliedRatePaise,
              sourceType: const Value('MEMBER_ATTENDANCE'),
              sourceId: Value(att.id),
            ),
          );
        }

        // Sponsor guest attendance charges (split across months by attendanceDate).
        final visits = await (_db.select(_db.guestVisits)
              ..where((v) =>
                  v.sponsorMemberId.equals(member.id) &
                  v.billingMode.equals('SPONSOR_BILL') &
                  v.status.equals('CANCELLED').not()))
            .get();
        final visitIds = visits.map((v) => v.id).toSet();
        if (visitIds.isNotEmpty) {
          final guestAtts = await (_db.select(_db.guestMealAttendance)
                ..where((g) => g.status.equals('VALID')))
              .get();
          for (final gAtt in guestAtts) {
            if (!visitIds.contains(gAtt.guestVisitId)) continue;
            if (gAtt.attendanceDate.compareTo(monthStart) < 0 ||
                gAtt.attendanceDate.compareTo(monthEnd) > 0) {
              continue;
            }
            if (billedSources.contains('GUEST_ATTENDANCE:${gAtt.id}')) continue;

            totalCharges += gAtt.appliedRatePaise;
            linesToInsert.add(
              MonthlyBillLinesCompanion.insert(
                id: _uuid.v4(),
                monthlyBillId: billId,
                lineType: 'GUEST',
                description: 'Guest Meal (${gAtt.attendanceDate})',
                quantityScaled: 10000,
                unitRatePaise: gAtt.appliedRatePaise,
                amountPaise: gAtt.appliedRatePaise,
                sourceType: const Value('GUEST_ATTENDANCE'),
                sourceId: Value(gAtt.id),
              ),
            );
          }
        }

        // Bar Member Account charges (billed at most once).
        final barSales = await (_db.select(_db.barSales)
              ..where((b) =>
                  b.memberId.equals(member.id) &
                  b.memberAccountPaise.isBiggerThanValue(0) &
                  b.status.equals('REVERSED').not()))
            .get();
        for (final sale in barSales) {
          if (sale.saleDate.compareTo(monthEnd) > 0) continue;
          if (billedSources.contains('BAR_SALE:${sale.id}')) continue;

          totalCharges += sale.memberAccountPaise;
          linesToInsert.add(
            MonthlyBillLinesCompanion.insert(
              id: _uuid.v4(),
              monthlyBillId: billId,
              lineType: 'BAR',
              description: 'Bar ${sale.transactionNo} (${sale.saleDate})',
              quantityScaled: 10000,
              unitRatePaise: sale.memberAccountPaise,
              amountPaise: sale.memberAccountPaise,
              sourceType: const Value('BAR_SALE'),
              sourceId: Value(sale.id),
            ),
          );
        }

        // Prior unpaid finalised bills carry-forward.
        final priorBills = await (_db.select(_db.monthlyBills)
              ..where((b) =>
                  b.memberId.equals(member.id) & b.status.equals('FINALISED')))
            .get();
        final prevOutstanding = priorBills.fold<int>(
          0,
          (s, b) => s + (b.netPayablePaise - b.paidAmountPaise).clamp(0, b.netPayablePaise),
        );

        final billNo = await _sequences.nextCode('BILL', defaultPadLength: 6);
        await _db.into(_db.monthlyBills).insert(
              MonthlyBillsCompanion.insert(
                id: billId,
                billNo: billNo,
                billingPeriodId: period.id,
                memberId: member.id,
                categoryIdSnapshot: member.currentCategoryId,
                previousOutstandingPaise: Value(prevOutstanding),
                totalChargesPaise: totalCharges,
                netPayablePaise: totalCharges,
                dueDate: dueDate,
                createdBy: actorUserId,
                createdAt: now,
              ),
            );

        for (final line in linesToInsert) {
          await _db.into(_db.monthlyBillLines).insert(line);
        }

        createdBillIds.add(billId);
      }

      await _db.into(_db.billingCalculationRuns).insert(
            BillingCalculationRunsCompanion.insert(
              id: _uuid.v4(),
              billingPeriodId: period.id,
              billsGeneratedCount: createdBillIds.length,
              runBy: actorUserId,
              runAt: now,
            ),
          );
    });

    return createdBillIds;
  }

  Future<void> approveDraftBill({
    required String billId,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.monthlyBills)
          ..where((b) => b.id.equals(billId) & b.status.equals('DRAFT')))
        .write(
      MonthlyBillsCompanion(
        status: const Value('APPROVED'),
        approvedBy: Value(actorUserId),
        approvedAt: Value(now),
      ),
    );
  }

  Future<int> finaliseBill({
    required String billId,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    var advanceApplied = 0;

    await _db.transaction(() async {
      final bill = await (_db.select(_db.monthlyBills)
            ..where((b) => b.id.equals(billId)))
          .getSingleOrNull();
      if (bill == null ||
          (bill.status != 'DRAFT' && bill.status != 'APPROVED')) {
        throw StateError('Bill must be DRAFT or APPROVED to finalise.');
      }

      await (_db.update(_db.monthlyBills)..where((b) => b.id.equals(billId)))
          .write(
        MonthlyBillsCompanion(
          status: const Value('FINALISED'),
          finalisedBy: Value(actorUserId),
          finalisedAt: Value(now),
        ),
      );

      // Automatically apply available member advances via FIFO.
      advanceApplied = await _payments.applyAdvanceToBillInTx(
        memberId: bill.memberId,
        monthlyBillId: bill.id,
        billOutstandingPaise: bill.netPayablePaise - bill.paidAmountPaise,
        actorUserId: actorUserId,
      );

      final coaAccounts = await _db.select(_db.chartOfAccounts).get();
      if (coaAccounts.isNotEmpty) {
        final lines = await (_db.select(_db.monthlyBillLines)
              ..where((l) =>
                  l.monthlyBillId.equals(bill.id) &
                  l.isReversed.equals(false)))
            .get();
        final barTotal = lines
            .where((l) => l.lineType == 'BAR')
            .fold<int>(0, (s, l) => s + l.amountPaise);
        final nonBarNet = (bill.netPayablePaise - barTotal).clamp(0, bill.netPayablePaise);
        if (nonBarNet > 0) {
          await _accounting.postMappedEventInTx(
            eventCode: 'BILL_FINALISATION',
            entryDate: DateUtilities.todayIstIsoDate(),
            amountPaise: nonBarNet,
            narration: 'Monthly bill finalised: ${bill.billNo}',
            postedByUserId: actorUserId,
            sourceType: 'BILL_FINALISATION',
            sourceId: bill.id,
            memberId: bill.memberId,
          );
        }
      }

      await _audit.logEvent(
        eventType: 'MONTHLY_BILL_FINALISED',
        entityType: 'MONTHLY_BILL',
        entityId: billId,
        actorUserId: actorUserId,
        summary:
            'Finalised bill ${bill.billNo} (advance auto-applied: $advanceApplied paise).',
        createdAt: now,
      );
    });

    return advanceApplied;
  }

  Future<void> addDraftBillAdjustment({
    required String billId,
    required String adjustmentType, // CREDIT | DEBIT | PENALTY
    required int amountPaise,
    required String reason,
    required String actorUserId,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be positive.');
    if (reason.trim().isEmpty) throw ArgumentError('Reason is required.');

    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final bill = await (_db.select(_db.monthlyBills)
            ..where((b) => b.id.equals(billId)))
          .getSingle();
      if (bill.status == 'FINALISED' || bill.status == 'REVERSED') {
        throw StateError(
          'Finalised or reversed bills are immutable. Use reversal/next-month credit.',
        );
      }

      await _db.into(_db.billAdjustments).insert(
            BillAdjustmentsCompanion.insert(
              id: _uuid.v4(),
              monthlyBillId: billId,
              adjustmentType: adjustmentType,
              amountPaise: amountPaise,
              reason: reason.trim(),
              createdBy: actorUserId,
              createdAt: now,
            ),
          );

      final isCredit = adjustmentType == 'CREDIT';
      await _db.into(_db.monthlyBillLines).insert(
            MonthlyBillLinesCompanion.insert(
              id: _uuid.v4(),
              monthlyBillId: billId,
              lineType: isCredit ? 'CREDIT' : adjustmentType,
              description: reason.trim(),
              quantityScaled: 10000,
              unitRatePaise: amountPaise,
              amountPaise: isCredit ? -amountPaise : amountPaise,
            ),
          );

      final newCharges =
          isCredit ? bill.totalChargesPaise : bill.totalChargesPaise + amountPaise;
      final newCredits =
          isCredit ? bill.totalCreditsPaise + amountPaise : bill.totalCreditsPaise;
      final newNet = (newCharges - newCredits).clamp(0, 1 << 60);

      await (_db.update(_db.monthlyBills)..where((b) => b.id.equals(billId)))
          .write(
        MonthlyBillsCompanion(
          totalChargesPaise: Value(newCharges),
          totalCreditsPaise: Value(newCredits),
          netPayablePaise: Value(newNet),
        ),
      );
    });
  }

  Future<List<MonthlyBillView>> listBills({String? periodMonth}) async {
    final bills = await (_db.select(_db.monthlyBills)
          ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
        .get();
    final periods = await _db.select(_db.billingPeriods).get();
    final periodMap = {for (final p in periods) p.id: p.periodMonth};
    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m};

    return bills.where((b) {
      if (periodMonth != null &&
          periodMonth.isNotEmpty &&
          periodMap[b.billingPeriodId] != periodMonth) {
        return false;
      }
      return true;
    }).map((b) {
      final m = memberMap[b.memberId];
      return MonthlyBillView(
        id: b.id,
        billNo: b.billNo,
        periodMonth: periodMap[b.billingPeriodId] ?? '',
        memberId: b.memberId,
        memberCode: m?.memberCode ?? '',
        memberName: m?.fullName ?? '',
        previousOutstandingPaise: b.previousOutstandingPaise,
        totalChargesPaise: b.totalChargesPaise,
        totalCreditsPaise: b.totalCreditsPaise,
        netPayablePaise: b.netPayablePaise,
        paidAmountPaise: b.paidAmountPaise,
        dueDate: b.dueDate,
        status: b.status,
      );
    }).toList();
  }

  Future<List<MonthlyBillLineView>> listBillLines(String billId) async {
    final rows = await (_db.select(_db.monthlyBillLines)
          ..where((l) => l.monthlyBillId.equals(billId)))
        .get();
    return rows
        .map(
          (l) => MonthlyBillLineView(
            id: l.id,
            lineType: l.lineType,
            description: l.description,
            quantityScaled: l.quantityScaled,
            unitRatePaise: l.unitRatePaise,
            amountPaise: l.amountPaise,
          ),
        )
        .toList();
  }
}
