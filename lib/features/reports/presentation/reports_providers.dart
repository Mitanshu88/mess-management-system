import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/report_repository.dart';
import '../domain/report_models.dart';

final reportRepositoryProvider = FutureProvider<ReportRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return ReportRepository(db);
});

final operationalDashboardProvider =
    FutureProvider<OperationalDashboardSummary>((ref) async {
  final repo = await ref.watch(reportRepositoryProvider.future);
  return repo.getOperationalDashboard();
});

final attendanceReportProvider =
    FutureProvider.family<List<AttendanceReportRow>, ({String? from, String? to})>(
        (ref, range) async {
  final repo = await ref.watch(reportRepositoryProvider.future);
  return repo.getAttendanceReport(fromDate: range.from, toDate: range.to);
});

final billingCollectionReportProvider =
    FutureProvider.family<List<BillingCollectionReportRow>, String?>(
        (ref, periodMonth) async {
  final repo = await ref.watch(reportRepositoryProvider.future);
  return repo.getBillingCollectionReport(periodMonth: periodMonth);
});

final inventoryStockReportProvider =
    FutureProvider.family<List<InventoryStockReportRow>, bool>(
        (ref, lowStockOnly) async {
  final repo = await ref.watch(reportRepositoryProvider.future);
  return repo.getInventoryStockReport(lowStockOnly: lowStockOnly);
});

final barSalesReportProvider =
    FutureProvider.family<List<BarSalesReportRow>, ({String? from, String? to})>(
        (ref, range) async {
  final repo = await ref.watch(reportRepositoryProvider.future);
  return repo.getBarSalesReport(fromDate: range.from, toDate: range.to);
});

final reportExportHistoryProvider =
    FutureProvider<List<ReportExportView>>((ref) async {
  final repo = await ref.watch(reportRepositoryProvider.future);
  return repo.getExportHistory();
});
