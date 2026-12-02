import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../finance/data/finance_reports_repository.dart';
import '../domain/report_models.dart';
import 'report_export_service.dart';

class ReportRepository {
  ReportRepository(
    this._db, {
    AuditService? auditService,
    FinanceReportsRepository? financeReports,
  })  : _audit = auditService ?? AuditService(_db),
        _financeReports = financeReports ?? FinanceReportsRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final FinanceReportsRepository _financeReports;

  static const _uuid = Uuid();
  static const _dashboardCacheKey = 'OPERATIONAL_DASHBOARD';

  Future<OperationalDashboardSummary> getOperationalDashboard({
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now().toUtc();
    if (!forceRefresh) {
      final cached = await (_db.select(_db.dashboardCache)
            ..where((c) => c.cacheKey.equals(_dashboardCacheKey)))
          .getSingleOrNull();
      if (cached != null && cached.expiresAt.isAfter(now)) {
        final map = jsonDecode(cached.payloadJson) as Map<String, dynamic>;
        return OperationalDashboardSummary.fromJson(map);
      }
    }

    final todayIst = DateUtilities.todayIstIsoDate();
    final currentMonth = todayIst.substring(0, 7);

    final allMembers = await _db.select(_db.members).get();
    final activeMembers =
        allMembers.where((m) => m.status == 'ACTIVE').length;
    final inactiveMembers = allMembers.length - activeMembers;

    final todaySessions = await (_db.select(_db.mealSessions)
          ..where((s) => s.sessionDate.equals(todayIst)))
        .get();
    final todaySessionIds = todaySessions.map((s) => s.id).toSet();

    var todayMemberAttendance = 0;
    if (todaySessionIds.isNotEmpty) {
      final memAtt = await (_db.select(_db.memberMealAttendance)
            ..where((a) =>
                a.mealSessionId.isIn(todaySessionIds) &
                a.status.equals('VALID')))
          .get();
      todayMemberAttendance = memAtt.length;
    }

    final guestAtt = await (_db.select(_db.guestMealAttendance)
          ..where((a) =>
              a.attendanceDate.equals(todayIst) & a.status.equals('VALID')))
        .get();
    final todayGuestAttendance = guestAtt.length;

    final activeVisits = await (_db.select(_db.guestVisits)
          ..where((v) => v.status.equals('ACTIVE')))
        .get();

    final openAlerts = await (_db.select(_db.inventoryAlerts)
          ..where((a) => a.isResolved.equals(false)))
        .get();

    final pendingApprovals = await (_db.select(_db.approvalRequests)
          ..where((r) => r.status.equals('PENDING')))
        .get();

    final todayBarSales = await (_db.select(_db.barSales)
          ..where((b) =>
              b.saleDate.equals(todayIst) & b.status.equals('COMPLETED')))
        .get();
    final todayBarSalesPaise =
        todayBarSales.fold<int>(0, (s, b) => s + b.totalPaise);

    final currentPeriod = await (_db.select(_db.billingPeriods)
          ..where((p) => p.periodMonth.equals(currentMonth)))
        .getSingleOrNull();
    var monthlyBilledPaise = 0;
    var monthlyCollectedPaise = 0;
    if (currentPeriod != null) {
      final periodBills = await (_db.select(_db.monthlyBills)
            ..where((b) =>
                b.billingPeriodId.equals(currentPeriod.id) &
                b.status.equals('REVERSED').not()))
          .get();
      monthlyBilledPaise =
          periodBills.fold<int>(0, (s, b) => s + b.netPayablePaise);
      monthlyCollectedPaise =
          periodBills.fold<int>(0, (s, b) => s + b.paidAmountPaise);
    }

    final fin = await _financeReports.getDashboardSummary();

    final summary = OperationalDashboardSummary(
      activeMembers: activeMembers,
      inactiveMembers: inactiveMembers,
      todayMemberAttendance: todayMemberAttendance,
      todayGuestAttendance: todayGuestAttendance,
      activeGuestVisits: activeVisits.length,
      lowStockAlertCount: openAlerts.length,
      pendingApprovalsCount: pendingApprovals.length,
      todayBarSalesPaise: todayBarSalesPaise,
      monthlyBilledPaise: monthlyBilledPaise,
      monthlyCollectedPaise: monthlyCollectedPaise,
      totalIncomePaise: fin.totalIncomePaise,
      totalExpensesPaise: fin.totalExpensesPaise,
      outstandingReceivablesPaise: fin.outstandingReceivablesPaise,
      supplierPayablesPaise: fin.supplierPayablesPaise,
      currentPeriodMonth: fin.currentPeriodMonth,
      currentPeriodStatus: fin.currentPeriodStatus,
      computedAt: now,
    );

    await _db.into(_db.dashboardCache).insertOnConflictUpdate(
          DashboardCacheCompanion.insert(
            cacheKey: _dashboardCacheKey,
            payloadJson: jsonEncode(summary.toJson()),
            computedAt: now,
            expiresAt: now.add(const Duration(minutes: 5)),
          ),
        );

    return summary;
  }

  Future<List<AttendanceReportRow>> getAttendanceReport({
    String? fromDate,
    String? toDate,
  }) async {
    final mealTypes = await _db.select(_db.mealTypes).get();
    final mealTypeMap = {for (final m in mealTypes) m.id: m.name};

    var sessionsQuery = _db.select(_db.mealSessions);
    if (fromDate != null && fromDate.isNotEmpty) {
      sessionsQuery = sessionsQuery
        ..where((s) => s.sessionDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null && toDate.isNotEmpty) {
      sessionsQuery = sessionsQuery
        ..where((s) => s.sessionDate.isSmallerOrEqualValue(toDate));
    }
    sessionsQuery = sessionsQuery
      ..orderBy([(s) => OrderingTerm.desc(s.sessionDate)]);

    final sessions = await sessionsQuery.get();
    if (sessions.isEmpty) return [];

    final sessionIds = sessions.map((s) => s.id).toSet();
    final memberAtts = await (_db.select(_db.memberMealAttendance)
          ..where((a) =>
              a.mealSessionId.isIn(sessionIds) & a.status.equals('VALID')))
        .get();
    final guestAtts = await (_db.select(_db.guestMealAttendance)
          ..where((a) =>
              a.mealSessionId.isIn(sessionIds) & a.status.equals('VALID')))
        .get();

    final memCountBySess = <String, int>{};
    final memChargeBySess = <String, int>{};
    for (final a in memberAtts) {
      memCountBySess[a.mealSessionId] =
          (memCountBySess[a.mealSessionId] ?? 0) + 1;
      memChargeBySess[a.mealSessionId] =
          (memChargeBySess[a.mealSessionId] ?? 0) + a.appliedRatePaise;
    }

    final guestCountBySess = <String, int>{};
    final guestChargeBySess = <String, int>{};
    for (final a in guestAtts) {
      guestCountBySess[a.mealSessionId] =
          (guestCountBySess[a.mealSessionId] ?? 0) + 1;
      guestChargeBySess[a.mealSessionId] =
          (guestChargeBySess[a.mealSessionId] ?? 0) + a.appliedRatePaise;
    }

    return sessions.map((s) {
      return AttendanceReportRow(
        operationalDate: s.sessionDate,
        mealTypeName: mealTypeMap[s.mealTypeId] ?? s.mealTypeId,
        memberCount: memCountBySess[s.id] ?? 0,
        guestCount: guestCountBySess[s.id] ?? 0,
        memberChargesPaise: memChargeBySess[s.id] ?? 0,
        guestChargesPaise: guestChargeBySess[s.id] ?? 0,
      );
    }).toList();
  }

  Future<List<BillingCollectionReportRow>> getBillingCollectionReport({
    String? periodMonth,
  }) async {
    final periods = await _db.select(_db.billingPeriods).get();
    final periodMap = {for (final p in periods) p.id: p.periodMonth};

    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m};

    var query = _db.select(_db.monthlyBills)
      ..where((b) => b.status.equals('REVERSED').not())
      ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]);

    if (periodMonth != null && periodMonth.isNotEmpty) {
      final matchingIds = periods
          .where((p) => p.periodMonth == periodMonth)
          .map((p) => p.id)
          .toSet();
      if (matchingIds.isEmpty) return [];
      query = query..where((b) => b.billingPeriodId.isIn(matchingIds));
    }

    final bills = await query.get();
    return bills.map((b) {
      final m = memberMap[b.memberId];
      final outstanding = (b.netPayablePaise - b.paidAmountPaise).clamp(0, b.netPayablePaise);
      return BillingCollectionReportRow(
        billNumber: b.billNo,
        memberCode: m?.memberCode ?? '',
        memberName: m?.fullName ?? b.memberId,
        periodMonth: periodMap[b.billingPeriodId] ?? '',
        totalPayablePaise: b.netPayablePaise,
        paidAmountPaise: b.paidAmountPaise,
        outstandingPaise: outstanding,
        status: b.status,
      );
    }).toList();
  }

  Future<List<InventoryStockReportRow>> getInventoryStockReport({
    bool lowStockOnly = false,
  }) async {
    final items = await (_db.select(_db.inventoryItems)
          ..where((i) => i.isActive.equals(true))
          ..orderBy([(i) => OrderingTerm.asc(i.itemCode)]))
        .get();
    final cats = await _db.select(_db.inventoryCategories).get();
    final catMap = {for (final c in cats) c.id: c.name};
    final units = await _db.select(_db.units).get();
    final unitMap = {for (final u in units) u.id: u.code};

    final batches = await (_db.select(_db.inventoryBatches)
          ..where((b) =>
              b.batchStatus.equals('AVAILABLE') &
              b.remainingQtyScaled.isBiggerThanValue(0)))
        .get();

    final qtyByItem = <String, int>{};
    final valByItem = <String, int>{};
    for (final b in batches) {
      qtyByItem[b.inventoryItemId] =
          (qtyByItem[b.inventoryItemId] ?? 0) + b.remainingQtyScaled;
      valByItem[b.inventoryItemId] =
          (valByItem[b.inventoryItemId] ?? 0) +
              ((b.remainingQtyScaled * b.unitCostPaise) ~/ 10000);
    }

    final rows = items.map((item) {
      final qty = qtyByItem[item.id] ?? 0;
      final isLow = qty <= item.reorderLevelScaled;
      return InventoryStockReportRow(
        itemCode: item.itemCode,
        itemName: item.name,
        categoryName: catMap[item.categoryId] ?? '',
        unitCode: unitMap[item.baseUnitId] ?? '',
        currentQtyScaled: qty,
        reorderLevelScaled: item.reorderLevelScaled,
        valuationPaise: valByItem[item.id] ?? 0,
        isLowStock: isLow,
      );
    }).toList();

    if (lowStockOnly) {
      return rows.where((r) => r.isLowStock).toList();
    }
    return rows;
  }

  Future<List<BarSalesReportRow>> getBarSalesReport({
    String? fromDate,
    String? toDate,
  }) async {
    final members = await _db.select(_db.members).get();
    final memberMap = {for (final m in members) m.id: m.fullName};

    var query = _db.select(_db.barSales);
    if (fromDate != null && fromDate.isNotEmpty) {
      query = query..where((b) => b.saleDate.isBiggerOrEqualValue(fromDate));
    }
    if (toDate != null && toDate.isNotEmpty) {
      query = query..where((b) => b.saleDate.isSmallerOrEqualValue(toDate));
    }
    query = query..orderBy([(b) => OrderingTerm.desc(b.soldAt)]);

    final sales = await query.get();
    return sales.map((s) {
      final memberName = s.memberId != null
          ? (memberMap[s.memberId!] ?? s.customerName ?? 'Member')
          : (s.customerName ?? 'Walk-in');
      return BarSalesReportRow(
        saleNumber: s.transactionNo,
        saleDate: s.saleDate,
        saleType: s.saleType,
        memberName: memberName,
        subtotalPaise: s.subtotalPaise,
        discountPaise: s.discountPaise,
        finalAmountPaise: s.totalPaise,
        status: s.status,
      );
    }).toList();
  }

  Future<ReportExportView> exportReport({
    required ReportExportPayload payload,
    required String format,
    required String actorUserId,
    required Directory exportDir,
    Map<String, Object?> filters = const {},
  }) async {
    final normalizedFormat = format.toUpperCase();
    if (!const {'PDF', 'CSV', 'XLSX'}.contains(normalizedFormat)) {
      throw ArgumentError('Unsupported export format: $format');
    }

    final file = await ReportExportService.writeExportFile(
      directory: exportDir,
      payload: payload,
      format: normalizedFormat,
    );

    final now = DateTime.now().toUtc();
    final exportId = _uuid.v4();
    final filtersJson = jsonEncode(filters);

    final actor = await (_db.select(_db.staffUsers)
          ..where((u) => u.id.equals(actorUserId)))
        .getSingleOrNull();

    await _db.transaction(() async {
      await _db.into(_db.reportExports).insert(
            ReportExportsCompanion.insert(
              id: exportId,
              reportCode: payload.reportCode,
              exportFormat: normalizedFormat,
              filtersJson: filtersJson,
              filePath: file.path,
              exportedBy: actorUserId,
              exportedAt: now,
            ),
          );

      await _audit.logEvent(
        eventType: 'REPORT_EXPORTED',
        entityType: 'REPORT_EXPORT',
        entityId: exportId,
        actorUserId: actorUserId,
        summary:
            'Exported ${payload.reportCode} as $normalizedFormat to ${file.path}.',
        afterData: {
          'reportCode': payload.reportCode,
          'format': normalizedFormat,
          'filePath': file.path,
          'rowCount': payload.rows.length,
        },
        createdAt: now,
      );
    });

    return ReportExportView(
      id: exportId,
      reportCode: payload.reportCode,
      exportFormat: normalizedFormat,
      filtersJson: filtersJson,
      filePath: file.path,
      exportedBy: actorUserId,
      exportedByName: actor?.fullName ?? 'System',
      exportedAt: now,
    );
  }

  Future<List<ReportExportView>> getExportHistory({int limit = 50}) async {
    final rows = await (_db.select(_db.reportExports)
          ..orderBy([(e) => OrderingTerm.desc(e.exportedAt)])
          ..limit(limit))
        .get();
    final users = await _db.select(_db.staffUsers).get();
    final userMap = {for (final u in users) u.id: u.fullName};

    return rows
        .map(
          (r) => ReportExportView(
            id: r.id,
            reportCode: r.reportCode,
            exportFormat: r.exportFormat,
            filtersJson: r.filtersJson,
            filePath: r.filePath,
            exportedBy: r.exportedBy,
            exportedByName: userMap[r.exportedBy] ?? r.exportedBy,
            exportedAt: r.exportedAt,
          ),
        )
        .toList();
  }
}
