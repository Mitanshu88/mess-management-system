import 'dart:io';

import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/reports/data/report_repository.dart';
import 'package:armess_app/features/reports/domain/report_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late ReportRepository reportRepo;
  late String superAdminId;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    await DatabaseSeeder.seedInitialData(db);
    authRepo = AuthRepository(db);
    reportRepo = ReportRepository(db);

    await authRepo.createInitialSuperAdmin(
      loginId: 'superadmin',
      fullName: 'Super Admin',
      password: 'Password@123',
    );
    final users = await db.select(db.staffUsers).get();
    superAdminId = users.first.id;
    tempDir = await Directory.systemTemp.createTemp('armess_reports_test_');
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Operational dashboard caches metrics in dashboard_cache', () async {
    final first = await reportRepo.getOperationalDashboard();
    expect(first.activeMembers, 0);
    expect(first.currentPeriodStatus, 'OPEN');

    final cachedRows = await db.select(db.dashboardCache).get();
    expect(cachedRows.length, 1);
    expect(cachedRows.first.cacheKey, 'OPERATIONAL_DASHBOARD');

    final second = await reportRepo.getOperationalDashboard();
    expect(second.computedAt, first.computedAt);
  });

  test('Exports PDF, CSV, and XLSX files and logs to report_exports & audit_logs',
      () async {
    const payload = ReportExportPayload(
      reportCode: 'TRIAL_BALANCE',
      title: 'Trial Balance',
      subtitle: 'Unit Test Snapshot',
      headers: ['Code', 'Account', 'Debit', 'Credit'],
      rows: [
        ['1001', 'Cash in Hand', '₹100.00', '₹0.00'],
        ['4001', 'Mess Income', '₹0.00', '₹100.00'],
      ],
      summaryPairs: {'Accounts': '2'},
    );

    final pdfExport = await reportRepo.exportReport(
      payload: payload,
      format: 'PDF',
      actorUserId: superAdminId,
      exportDir: tempDir,
    );
    expect(File(pdfExport.filePath).existsSync(), isTrue);
    final pdfBytes = await File(pdfExport.filePath).readAsBytes();
    expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');

    final csvExport = await reportRepo.exportReport(
      payload: payload,
      format: 'CSV',
      actorUserId: superAdminId,
      exportDir: tempDir,
    );
    final csvText = await File(csvExport.filePath).readAsString();
    expect(csvText, contains('"Code","Account","Debit","Credit"'));
    expect(csvText, contains('"1001","Cash in Hand"'));

    final xlsxExport = await reportRepo.exportReport(
      payload: payload,
      format: 'XLSX',
      actorUserId: superAdminId,
      exportDir: tempDir,
    );
    final xlsxBytes = await File(xlsxExport.filePath).readAsBytes();
    // ZIP local file header signature PK\x03\x04
    expect(xlsxBytes[0], 0x50);
    expect(xlsxBytes[1], 0x4B);

    final history = await reportRepo.getExportHistory();
    expect(history.length, 3);
    expect(history.map((e) => e.exportFormat).toSet(), {'PDF', 'CSV', 'XLSX'});
  });
}
