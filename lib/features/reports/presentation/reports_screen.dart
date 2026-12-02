import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../finance/presentation/finance_providers.dart';
import '../domain/report_models.dart';
import 'reports_providers.dart';

String _fmtPaise(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';
String _fmtQty(int scaled) => (scaled / 10000).toStringAsFixed(4);

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(operationalDashboardProvider);
    ref.invalidate(attendanceReportProvider);
    ref.invalidate(billingCollectionReportProvider);
    ref.invalidate(inventoryStockReportProvider);
    ref.invalidate(barSalesReportProvider);
    ref.invalidate(trialBalanceProvider);
    ref.invalidate(incomeExpenditureProvider);
    ref.invalidate(balanceSheetProvider);
    ref.invalidate(reportExportHistoryProvider);
  }

  Future<void> _exportPayload(
    ReportExportPayload payload,
    String format, {
    Map<String, Object?> filters = const {},
  }) async {
    final session = ref.read(authControllerProvider).value?.session;
    if (session == null) return;

    try {
      final repo = await ref.read(reportRepositoryProvider.future);
      final docsDir = await getApplicationDocumentsDirectory();
      final exportDir = Directory(
        '${docsDir.path}${Platform.pathSeparator}armess_exports',
      );
      final result = await repo.exportReport(
        payload: payload,
        format: format,
        actorUserId: session.userId,
        exportDir: exportDir,
        filters: filters,
      );
      ref.invalidate(reportExportHistoryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported ${result.exportFormat}: ${result.filePath}'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh All',
            icon: const Icon(Icons.refresh),
            onPressed: _refreshAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview & KPIs'),
            Tab(text: 'Attendance'),
            Tab(text: 'Billing & Collections'),
            Tab(text: 'Inventory & Bar'),
            Tab(text: 'Financial Statements'),
            Tab(text: 'Export History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _OverviewKpiTab(onRefresh: _refreshAll),
          _AttendanceReportTab(onExport: _exportPayload),
          _BillingReportTab(onExport: _exportPayload),
          _InventoryBarReportTab(onExport: _exportPayload),
          _FinancialReportsTab(onExport: _exportPayload),
          const _ExportHistoryTab(),
        ],
      ),
    );
  }
}

class _ExportButtonsBar extends StatelessWidget {
  const _ExportButtonsBar({
    required this.onPdf,
    required this.onCsv,
    required this.onXlsx,
  });

  final VoidCallback onPdf;
  final VoidCallback onCsv;
  final VoidCallback onXlsx;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          onPressed: onPdf,
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          label: const Text('Export PDF'),
        ),
        FilledButton.tonalIcon(
          onPressed: onCsv,
          icon: const Icon(Icons.table_rows_outlined, size: 18),
          label: const Text('Export CSV'),
        ),
        FilledButton.tonalIcon(
          onPressed: onXlsx,
          icon: const Icon(Icons.grid_on_outlined, size: 18),
          label: const Text('Export XLSX'),
        ),
      ],
    );
  }
}

class _OverviewKpiTab extends ConsumerWidget {
  const _OverviewKpiTab({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDash = ref.watch(operationalDashboardProvider);
    return asyncDash.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading KPIs: $e')),
      data: (d) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Operational & Financial Snapshot (${d.currentPeriodMonth} • ${d.currentPeriodStatus})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final repo = await ref.read(reportRepositoryProvider.future);
                  await repo.getOperationalDashboard(forceRefresh: true);
                  onRefresh();
                },
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Recompute Cache'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _KpiCard('Active Members', '${d.activeMembers}',
                  subtitle: '${d.inactiveMembers} inactive'),
              _KpiCard('Today Member Meals', '${d.todayMemberAttendance}'),
              _KpiCard('Today Guest Meals', '${d.todayGuestAttendance}',
                  subtitle: '${d.activeGuestVisits} active visits'),
              _KpiCard('Low Stock Alerts', '${d.lowStockAlertCount}'),
              _KpiCard('Pending Approvals', '${d.pendingApprovalsCount}'),
              _KpiCard('Today Bar Sales', _fmtPaise(d.todayBarSalesPaise)),
              _KpiCard('Monthly Billed', _fmtPaise(d.monthlyBilledPaise),
                  subtitle: 'Collected: ${_fmtPaise(d.monthlyCollectedPaise)}'),
              _KpiCard('Total Income', _fmtPaise(d.totalIncomePaise)),
              _KpiCard('Total Expenses', _fmtPaise(d.totalExpensesPaise)),
              _KpiCard('Receivables', _fmtPaise(d.outstandingReceivablesPaise)),
              _KpiCard('Supplier Payables', _fmtPaise(d.supplierPayablesPaise)),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard(this.label, this.value, {this.subtitle});

  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceReportTab extends ConsumerStatefulWidget {
  const _AttendanceReportTab({required this.onExport});

  final Future<void> Function(
    ReportExportPayload payload,
    String format, {
    Map<String, Object?> filters,
  }) onExport;

  @override
  ConsumerState<_AttendanceReportTab> createState() =>
      _AttendanceReportTabState();
}

class _AttendanceReportTabState extends ConsumerState<_AttendanceReportTab> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  ReportExportPayload _buildPayload(List<AttendanceReportRow> rows) {
    final totalMeals = rows.fold<int>(0, (s, r) => s + r.totalCount);
    final totalCharges = rows.fold<int>(0, (s, r) => s + r.totalChargesPaise);
    return ReportExportPayload(
      reportCode: 'ATTENDANCE_SUMMARY',
      title: 'Meal Attendance Report',
      subtitle:
          'From: ${_fromController.text.isEmpty ? 'All' : _fromController.text} | To: ${_toController.text.isEmpty ? 'All' : _toController.text}',
      headers: const [
        'Date',
        'Meal Type',
        'Member Meals',
        'Guest Meals',
        'Total Meals',
        'Member Charges',
        'Guest Charges',
        'Total Charges',
      ],
      rows: rows
          .map((r) => [
                r.operationalDate,
                r.mealTypeName,
                '${r.memberCount}',
                '${r.guestCount}',
                '${r.totalCount}',
                _fmtPaise(r.memberChargesPaise),
                _fmtPaise(r.guestChargesPaise),
                _fmtPaise(r.totalChargesPaise),
              ])
          .toList(),
      summaryPairs: {
        'Sessions': '${rows.length}',
        'Total Meals': '$totalMeals',
        'Total Charges': _fmtPaise(totalCharges),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final range = (
      from: _fromController.text.trim().isEmpty
          ? null
          : _fromController.text.trim(),
      to: _toController.text.trim().isEmpty ? null : _toController.text.trim(),
    );
    final asyncRows = ref.watch(attendanceReportProvider(range));

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _fromController,
                  decoration: const InputDecoration(
                    labelText: 'From (YYYY-MM-DD)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _toController,
                  decoration: const InputDecoration(
                    labelText: 'To (YYYY-MM-DD)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => setState(() {}),
                child: const Text('Apply'),
              ),
              if (asyncRows.hasValue)
                _ExportButtonsBar(
                  onPdf: () => widget.onExport(
                    _buildPayload(asyncRows.value!),
                    'PDF',
                    filters: {'from': range.from, 'to': range.to},
                  ),
                  onCsv: () => widget.onExport(
                    _buildPayload(asyncRows.value!),
                    'CSV',
                    filters: {'from': range.from, 'to': range.to},
                  ),
                  onXlsx: () => widget.onExport(
                    _buildPayload(asyncRows.value!),
                    'XLSX',
                    filters: {'from': range.from, 'to': range.to},
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncRows.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (rows) {
                if (rows.isEmpty) {
                  return const Center(child: Text('No attendance sessions found.'));
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Meal')),
                        DataColumn(label: Text('Members'), numeric: true),
                        DataColumn(label: Text('Guests'), numeric: true),
                        DataColumn(label: Text('Total'), numeric: true),
                        DataColumn(label: Text('Charges'), numeric: true),
                      ],
                      rows: rows
                          .map((r) => DataRow(cells: [
                                DataCell(Text(r.operationalDate)),
                                DataCell(Text(r.mealTypeName)),
                                DataCell(Text('${r.memberCount}')),
                                DataCell(Text('${r.guestCount}')),
                                DataCell(Text('${r.totalCount}')),
                                DataCell(Text(_fmtPaise(r.totalChargesPaise))),
                              ]))
                          .toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BillingReportTab extends ConsumerStatefulWidget {
  const _BillingReportTab({required this.onExport});

  final Future<void> Function(
    ReportExportPayload payload,
    String format, {
    Map<String, Object?> filters,
  }) onExport;

  @override
  ConsumerState<_BillingReportTab> createState() => _BillingReportTabState();
}

class _BillingReportTabState extends ConsumerState<_BillingReportTab> {
  final _periodController = TextEditingController();

  @override
  void dispose() {
    _periodController.dispose();
    super.dispose();
  }

  ReportExportPayload _buildPayload(List<BillingCollectionReportRow> rows) {
    final totalBilled = rows.fold<int>(0, (s, r) => s + r.totalPayablePaise);
    final totalPaid = rows.fold<int>(0, (s, r) => s + r.paidAmountPaise);
    final totalOut = rows.fold<int>(0, (s, r) => s + r.outstandingPaise);

    return ReportExportPayload(
      reportCode: 'BILLING_COLLECTION',
      title: 'Monthly Billing & Collection Report',
      subtitle:
          'Period: ${_periodController.text.isEmpty ? 'All Periods' : _periodController.text}',
      headers: const [
        'Bill No',
        'Member Code',
        'Member Name',
        'Period',
        'Payable',
        'Paid',
        'Outstanding',
        'Status',
      ],
      rows: rows
          .map((r) => [
                r.billNumber,
                r.memberCode,
                r.memberName,
                r.periodMonth,
                _fmtPaise(r.totalPayablePaise),
                _fmtPaise(r.paidAmountPaise),
                _fmtPaise(r.outstandingPaise),
                r.status,
              ])
          .toList(),
      summaryPairs: {
        'Bills': '${rows.length}',
        'Total Payable': _fmtPaise(totalBilled),
        'Collected': _fmtPaise(totalPaid),
        'Outstanding': _fmtPaise(totalOut),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final period = _periodController.text.trim().isEmpty
        ? null
        : _periodController.text.trim();
    final asyncRows = ref.watch(billingCollectionReportProvider(period));

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 180,
                child: TextField(
                  controller: _periodController,
                  decoration: const InputDecoration(
                    labelText: 'Period (YYYY-MM)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => setState(() {}),
                child: const Text('Filter'),
              ),
              if (asyncRows.hasValue)
                _ExportButtonsBar(
                  onPdf: () => widget.onExport(
                    _buildPayload(asyncRows.value!),
                    'PDF',
                    filters: {'periodMonth': period},
                  ),
                  onCsv: () => widget.onExport(
                    _buildPayload(asyncRows.value!),
                    'CSV',
                    filters: {'periodMonth': period},
                  ),
                  onXlsx: () => widget.onExport(
                    _buildPayload(asyncRows.value!),
                    'XLSX',
                    filters: {'periodMonth': period},
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncRows.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (rows) {
                if (rows.isEmpty) {
                  return const Center(child: Text('No monthly bills found.'));
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Bill No')),
                        DataColumn(label: Text('Member')),
                        DataColumn(label: Text('Period')),
                        DataColumn(label: Text('Payable'), numeric: true),
                        DataColumn(label: Text('Paid'), numeric: true),
                        DataColumn(label: Text('Outstanding'), numeric: true),
                        DataColumn(label: Text('Status')),
                      ],
                      rows: rows
                          .map((r) => DataRow(cells: [
                                DataCell(Text(r.billNumber)),
                                DataCell(Text('${r.memberCode} - ${r.memberName}')),
                                DataCell(Text(r.periodMonth)),
                                DataCell(Text(_fmtPaise(r.totalPayablePaise))),
                                DataCell(Text(_fmtPaise(r.paidAmountPaise))),
                                DataCell(Text(_fmtPaise(r.outstandingPaise))),
                                DataCell(Text(r.status)),
                              ]))
                          .toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryBarReportTab extends ConsumerStatefulWidget {
  const _InventoryBarReportTab({required this.onExport});

  final Future<void> Function(
    ReportExportPayload payload,
    String format, {
    Map<String, Object?> filters,
  }) onExport;

  @override
  ConsumerState<_InventoryBarReportTab> createState() =>
      _InventoryBarReportTabState();
}

class _InventoryBarReportTabState
    extends ConsumerState<_InventoryBarReportTab> {
  bool _lowStockOnly = false;

  ReportExportPayload _buildInventoryPayload(List<InventoryStockReportRow> rows) {
    final totalVal = rows.fold<int>(0, (s, r) => s + r.valuationPaise);
    return ReportExportPayload(
      reportCode: 'INVENTORY_VALUATION',
      title: 'Inventory Stock & Valuation Report',
      subtitle: _lowStockOnly ? 'Low Stock Items Only' : 'All Active Items',
      headers: const [
        'Code',
        'Item Name',
        'Category',
        'Unit',
        'Available Qty',
        'Reorder Level',
        'Valuation',
        'Alert',
      ],
      rows: rows
          .map((r) => [
                r.itemCode,
                r.itemName,
                r.categoryName,
                r.unitCode,
                _fmtQty(r.currentQtyScaled),
                _fmtQty(r.reorderLevelScaled),
                _fmtPaise(r.valuationPaise),
                r.isLowStock ? 'LOW STOCK' : 'OK',
              ])
          .toList(),
      summaryPairs: {
        'Items': '${rows.length}',
        'Total Valuation': _fmtPaise(totalVal),
      },
    );
  }

  ReportExportPayload _buildBarPayload(List<BarSalesReportRow> rows) {
    final totalSales = rows.fold<int>(0, (s, r) => s + r.finalAmountPaise);
    return ReportExportPayload(
      reportCode: 'BAR_SALES',
      title: 'Bar Sales Report',
      subtitle: 'All Recorded Bar Transactions',
      headers: const [
        'Txn No',
        'Date',
        'Type',
        'Member / Customer',
        'Subtotal',
        'Discount',
        'Final Amount',
        'Status',
      ],
      rows: rows
          .map((r) => [
                r.saleNumber,
                r.saleDate,
                r.saleType,
                r.memberName,
                _fmtPaise(r.subtotalPaise),
                _fmtPaise(r.discountPaise),
                _fmtPaise(r.finalAmountPaise),
                r.status,
              ])
          .toList(),
      summaryPairs: {
        'Transactions': '${rows.length}',
        'Total Net Sales': _fmtPaise(totalSales),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final invAsync = ref.watch(inventoryStockReportProvider(_lowStockOnly));
    final barAsync =
        ref.watch(barSalesReportProvider((from: null, to: null)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Inventory Stock & Valuation',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Row(
              children: [
                FilterChip(
                  label: const Text('Low Stock Only'),
                  selected: _lowStockOnly,
                  onSelected: (v) => setState(() => _lowStockOnly = v),
                ),
                const SizedBox(width: 12),
                if (invAsync.hasValue)
                  _ExportButtonsBar(
                    onPdf: () => widget.onExport(
                      _buildInventoryPayload(invAsync.value!),
                      'PDF',
                      filters: {'lowStockOnly': _lowStockOnly},
                    ),
                    onCsv: () => widget.onExport(
                      _buildInventoryPayload(invAsync.value!),
                      'CSV',
                      filters: {'lowStockOnly': _lowStockOnly},
                    ),
                    onXlsx: () => widget.onExport(
                      _buildInventoryPayload(invAsync.value!),
                      'XLSX',
                      filters: {'lowStockOnly': _lowStockOnly},
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        invAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (rows) => rows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No matching inventory items.'),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Code')),
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Category')),
                      DataColumn(label: Text('Qty'), numeric: true),
                      DataColumn(label: Text('Valuation'), numeric: true),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: rows
                        .take(25)
                        .map((r) => DataRow(cells: [
                              DataCell(Text(r.itemCode)),
                              DataCell(Text(r.itemName)),
                              DataCell(Text(r.categoryName)),
                              DataCell(
                                  Text('${_fmtQty(r.currentQtyScaled)} ${r.unitCode}')),
                              DataCell(Text(_fmtPaise(r.valuationPaise))),
                              DataCell(Text(r.isLowStock ? 'LOW' : 'OK')),
                            ]))
                        .toList(),
                  ),
                ),
        ),
        const Divider(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Bar Sales Summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (barAsync.hasValue)
              _ExportButtonsBar(
                onPdf: () =>
                    widget.onExport(_buildBarPayload(barAsync.value!), 'PDF'),
                onCsv: () =>
                    widget.onExport(_buildBarPayload(barAsync.value!), 'CSV'),
                onXlsx: () =>
                    widget.onExport(_buildBarPayload(barAsync.value!), 'XLSX'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        barAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (rows) => rows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No bar sales recorded.'),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Txn No')),
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Type')),
                      DataColumn(label: Text('Customer')),
                      DataColumn(label: Text('Total'), numeric: true),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: rows
                        .take(25)
                        .map((r) => DataRow(cells: [
                              DataCell(Text(r.saleNumber)),
                              DataCell(Text(r.saleDate)),
                              DataCell(Text(r.saleType)),
                              DataCell(Text(r.memberName)),
                              DataCell(Text(_fmtPaise(r.finalAmountPaise))),
                              DataCell(Text(r.status)),
                            ]))
                        .toList(),
                  ),
                ),
        ),
      ],
    );
  }
}

class _FinancialReportsTab extends ConsumerWidget {
  const _FinancialReportsTab({required this.onExport});

  final Future<void> Function(
    ReportExportPayload payload,
    String format, {
    Map<String, Object?> filters,
  }) onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tbAsync = ref.watch(trialBalanceProvider);
    final ieAsync = ref.watch(incomeExpenditureProvider);
    final bsAsync = ref.watch(balanceSheetProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (ieAsync.hasValue && bsAsync.hasValue)
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _KpiCard(
                  'Total Income', _fmtPaise(ieAsync.value!.totalIncomePaise)),
              _KpiCard('Total Expenses',
                  _fmtPaise(ieAsync.value!.totalExpensePaise)),
              _KpiCard(
                  'Net Surplus', _fmtPaise(ieAsync.value!.netSurplusPaise)),
              _KpiCard(
                  'Total Assets', _fmtPaise(bsAsync.value!.totalAssetsPaise)),
              _KpiCard('Total Liabilities',
                  _fmtPaise(bsAsync.value!.totalLiabilitiesPaise)),
            ],
          ),
        const SizedBox(height: 16),
        tbAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error loading trial balance: $e'),
          data: (rows) {
            final payload = ReportExportPayload(
              reportCode: 'TRIAL_BALANCE',
              title: 'Trial Balance',
              subtitle: 'All Active Chart of Accounts',
              headers: const [
                'Code',
                'Account Name',
                'Group',
                'Debit',
                'Credit',
                'Net Balance',
              ],
              rows: rows
                  .map((r) => [
                        r.accountCode,
                        r.accountName,
                        r.groupType,
                        _fmtPaise(r.totalDebitPaise),
                        _fmtPaise(r.totalCreditPaise),
                        _fmtPaise(r.netBalancePaise),
                      ])
                  .toList(),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Trial Balance',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    _ExportButtonsBar(
                      onPdf: () => onExport(payload, 'PDF'),
                      onCsv: () => onExport(payload, 'CSV'),
                      onXlsx: () => onExport(payload, 'XLSX'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Code')),
                      DataColumn(label: Text('Account')),
                      DataColumn(label: Text('Group')),
                      DataColumn(label: Text('Debit'), numeric: true),
                      DataColumn(label: Text('Credit'), numeric: true),
                      DataColumn(label: Text('Net'), numeric: true),
                    ],
                    rows: rows
                        .map((r) => DataRow(cells: [
                              DataCell(Text(r.accountCode)),
                              DataCell(Text(r.accountName)),
                              DataCell(Text(r.groupType)),
                              DataCell(Text(_fmtPaise(r.totalDebitPaise))),
                              DataCell(Text(_fmtPaise(r.totalCreditPaise))),
                              DataCell(Text(_fmtPaise(r.netBalancePaise))),
                            ]))
                        .toList(),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ExportHistoryTab extends ConsumerWidget {
  const _ExportHistoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncHistory = ref.watch(reportExportHistoryProvider);
    return asyncHistory.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return const Center(child: Text('No exports recorded yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            return ListTile(
              leading: Chip(label: Text(item.exportFormat)),
              title: Text(item.reportCode),
              subtitle: Text(
                'By ${item.exportedByName} • ${item.exportedAt.toLocal()}\n${item.filePath}',
              ),
              isThreeLine: true,
            );
          },
        );
      },
    );
  }
}
