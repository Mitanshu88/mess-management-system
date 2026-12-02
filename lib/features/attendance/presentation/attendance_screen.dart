import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utilities/date_utilities.dart';
import '../../../core/widgets/enterprise_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/attendance_export_service.dart';
import '../domain/attendance_models.dart';
import 'attendance_providers.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _scanCtrl = TextEditingController();
  final _scanFocus = FocusNode();

  late String _selectedDate;
  String? _selectedSessionId;
  ScanAttendanceResult? _lastScanResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _selectedDate = DateUtilities.todayIstIsoDate();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scanCtrl.dispose();
    _scanFocus.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(dailyAttendanceDashboardProvider(_selectedDate));
    ref.invalidate(memberAttendanceListProvider(_selectedDate));
  }

  Future<void> _prepareToday() async {
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (actorId == null) return;
    final repo = await ref.read(attendanceRepositoryProvider.future);
    final sessions = await repo.prepareSessionsForDate(
      sessionDate: _selectedDate,
      actorUserId: actorId,
    );
    if (sessions.isNotEmpty && _selectedSessionId == null) {
      setState(() => _selectedSessionId = sessions.first.id);
    }
    _refresh();
  }

  Future<void> _submitQrToken(String token) async {
    final sessionId = _selectedSessionId;
    final actorId = ref.read(authControllerProvider).value?.session?.userId;
    if (sessionId == null || actorId == null) return;

    final repo = await ref.read(attendanceRepositoryProvider.future);
    final res = await repo.scanQrForAttendance(
      rawQrToken: token,
      mealSessionId: sessionId,
      recordedByUserId: actorId,
    );

    if (mounted) {
      setState(() => _lastScanResult = res);
      _scanCtrl.clear();
      _scanFocus.requestFocus();
      _refresh();
    }
  }

  Future<void> _openMobileCameraScanner() async {
    final scanned = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scan Member / Guest QR'),
        content: SizedBox(
          width: 320,
          height: 320,
          child: MobileScanner(
            onDetect: (capture) {
              final code = capture.barcodes.firstOrNull?.rawValue;
              if (code != null && code.isNotEmpty) {
                Navigator.of(ctx).pop(code);
              }
            },
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (scanned != null && scanned.isNotEmpty) {
      await _submitQrToken(scanned);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboardAsync =
        ref.watch(dailyAttendanceDashboardProvider(_selectedDate));
    final recordsAsync =
        ref.watch(memberAttendanceListProvider(_selectedDate));
    final isSuperAdmin =
        ref.watch(authControllerProvider).value?.isSuperAdmin ?? false;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'QR Meal Attendance',
            subtitle: 'Operational Date (IST): $_selectedDate',
            trailing: FilledButton.icon(
              onPressed: _prepareToday,
              icon: const Icon(Icons.play_circle_outline, size: 18),
              label: const Text("Prepare Today's Sessions"),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(text: 'QR Scanner & Sessions'),
              Tab(text: 'Daily Summary'),
              Tab(text: 'Records & Exports'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildScannerTab(dashboardAsync, isSuperAdmin),
                _buildSummaryTab(dashboardAsync),
                _buildRecordsTab(recordsAsync, isSuperAdmin),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerTab(
    AsyncValue<DailyAttendanceDashboard> dashboardAsync,
    bool isSuperAdmin,
  ) {
    final isMobileCameraSupported = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    return dashboardAsync.when(
      loading: () => const LoadingStateView(message: 'Loading sessions...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (dash) {
        if (dash.sessions.isEmpty) {
          return EmptyStateView(
            title: 'No Meal Sessions Prepared',
            subtitle: 'Prepare meal sessions for $_selectedDate to start scanning.',
            action: FilledButton(
              onPressed: _prepareToday,
              child: const Text("Prepare Today's Sessions"),
            ),
          );
        }

        _selectedSessionId ??= dash.sessions.first.id;
        final currentSession = dash.sessions.firstWhere(
          (s) => s.id == _selectedSessionId,
          orElse: () => dash.sessions.first,
        );

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EnterpriseCard(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...dash.sessions.map((s) {
                      final selected = s.id == currentSession.id;
                      return ChoiceChip(
                        label: Text(
                          '${s.mealTypeName} (${s.status}) · ${s.memberCount}+${s.guestCount}G',
                        ),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedSessionId = s.id),
                      );
                    }),
                    if (currentSession.status != 'CLOSED')
                      OutlinedButton.icon(
                        onPressed: () async {
                          final actorId = ref
                              .read(authControllerProvider)
                              .value
                              ?.session
                              ?.userId;
                          if (actorId == null) return;
                          final repo = await ref
                              .read(attendanceRepositoryProvider.future);
                          await repo.closeMealSession(
                            sessionId: currentSession.id,
                            actorUserId: actorId,
                          );
                          _refresh();
                        },
                        icon: const Icon(Icons.lock_outline, size: 16),
                        label: const Text('Close Session'),
                      )
                    else if (isSuperAdmin)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final actorId = ref
                              .read(authControllerProvider)
                              .value
                              ?.session
                              ?.userId;
                          if (actorId == null) return;
                          final repo = await ref
                              .read(attendanceRepositoryProvider.future);
                          await repo.reopenMealSession(
                            sessionId: currentSession.id,
                            superAdminUserId: actorId,
                            reason: 'Reopened for correction',
                          );
                          _refresh();
                        },
                        icon: const Icon(Icons.lock_open, size: 16),
                        label: const Text('Reopen Session'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              EnterpriseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Fast QR Scan · ${currentSession.mealTypeName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _scanCtrl,
                            focusNode: _scanFocus,
                            autofocus: true,
                            decoration: const InputDecoration(
                              hintText:
                                  'Scan QR with USB/desktop scanner or paste token and press Enter',
                              prefixIcon: Icon(Icons.qr_code_scanner),
                            ),
                            onSubmitted: _submitQrToken,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton(
                          onPressed: () => _submitQrToken(_scanCtrl.text),
                          child: const Text('Mark'),
                        ),
                        if (isMobileCameraSupported) ...[
                          const SizedBox(width: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: _openMobileCameraScanner,
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ],
                      ],
                    ),
                    if (_lastScanResult != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _ScanFeedbackBanner(result: _lastScanResult!),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryTab(AsyncValue<DailyAttendanceDashboard> dashboardAsync) {
    return dashboardAsync.when(
      loading: () => const LoadingStateView(message: 'Loading summary...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (dash) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                SizedBox(
                  width: 240,
                  child: MetricSummaryCard(
                    title: 'Active Members',
                    value: '${dash.totalActiveMembers}',
                    icon: Icons.people_outline,
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: MetricSummaryCard(
                    title: 'Member Meals Today',
                    value: '${dash.totalMemberMealsToday}',
                    icon: Icons.restaurant_outlined,
                    accentColor: AppTheme.successGreen,
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: MetricSummaryCard(
                    title: 'Guest Meals Today',
                    value: '${dash.totalGuestMealsToday}',
                    icon: Icons.person_add_alt_1_outlined,
                    accentColor: AppTheme.secondaryTeal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            EnterpriseCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Category-Wise Present Today',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const Divider(height: 16),
                  ...dash.categoryStats.map(
                    (c) => ListTile(
                      dense: true,
                      title: Text(c.categoryName),
                      trailing: Text(
                        '${c.presentCount} / ${c.totalActiveCount}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            EnterpriseCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Absent Members (${dash.absentMembers.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const Divider(height: 16),
                  if (dash.absentMembers.isEmpty)
                    const Text('All active members have attended at least one meal.')
                  else
                    ...dash.absentMembers.take(25).map(
                          (m) => ListTile(
                            dense: true,
                            title: Text('${m.memberCode} · ${m.fullName}'),
                            subtitle: Text(m.categoryName),
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordsTab(
    AsyncValue<List<MemberAttendanceView>> recordsAsync,
    bool isSuperAdmin,
  ) {
    return recordsAsync.when(
      loading: () => const LoadingStateView(message: 'Loading records...'),
      error: (e, _) => ErrorStateView(message: e.toString()),
      data: (records) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: records.isEmpty
                      ? null
                      : () async {
                          final csv = AttendanceExportService.toCsv(records);
                          final dir = await getApplicationDocumentsDirectory();
                          final file = File(
                            '${dir.path}${Platform.pathSeparator}attendance_$_selectedDate.csv',
                          );
                          await file.writeAsString(csv);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Saved CSV: ${file.path}')),
                            );
                          }
                        },
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Export CSV'),
                ),
                OutlinedButton.icon(
                  onPressed: records.isEmpty
                      ? null
                      : () async {
                          final xls = AttendanceExportService.toExcelXml(records);
                          final dir = await getApplicationDocumentsDirectory();
                          final file = File(
                            '${dir.path}${Platform.pathSeparator}attendance_$_selectedDate.xls',
                          );
                          await file.writeAsString(xls);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Saved Excel: ${file.path}')),
                            );
                          }
                        },
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('Export Excel'),
                ),
                OutlinedButton.icon(
                  onPressed: records.isEmpty
                      ? null
                      : () async {
                          final pdf = await AttendanceExportService.toPdf(
                            records,
                            title: 'MESS Attendance Report - $_selectedDate',
                          );
                          await Printing.layoutPdf(onLayout: (_) async => pdf);
                        },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Export PDF'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: records.isEmpty
                  ? const EmptyStateView(
                      title: 'No Attendance Records',
                      subtitle: 'Scanned attendance records will appear here.',
                    )
                  : ListView.separated(
                      itemCount: records.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final r = records[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              '${r.memberCode} · ${r.memberName} (${r.mealTypeName})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${r.categoryName} · ₹${(r.appliedRatePaise / 100).toStringAsFixed(2)} · ${r.status}',
                            ),
                            trailing: isSuperAdmin && r.status == 'VALID'
                                ? IconButton(
                                    tooltip: 'Void Attendance (Super Admin)',
                                    icon: const Icon(
                                      Icons.block,
                                      color: AppTheme.dangerRed,
                                    ),
                                    onPressed: () async {
                                      final actorId = ref
                                          .read(authControllerProvider)
                                          .value
                                          ?.session
                                          ?.userId;
                                      if (actorId == null) return;
                                      final repo = await ref.read(
                                        attendanceRepositoryProvider.future,
                                      );
                                      await repo.correctAttendance(
                                        superAdminUserId: actorId,
                                        action: 'VOID',
                                        targetAttendanceId: r.id,
                                        reason: 'Voided by Super Admin',
                                      );
                                      _refresh();
                                    },
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ScanFeedbackBanner extends StatelessWidget {
  const _ScanFeedbackBanner({required this.result});

  final ScanAttendanceResult result;

  @override
  Widget build(BuildContext context) {
    final color = switch (result.outcome) {
      ScanOutcome.success => AppTheme.successGreen,
      ScanOutcome.duplicate => AppTheme.warningAmber,
      ScanOutcome.rejected => AppTheme.dangerRed,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color,
            foregroundColor: Colors.white,
            child: Icon(
              result.outcome == ScanOutcome.success
                  ? Icons.check
                  : result.outcome == ScanOutcome.duplicate
                      ? Icons.warning_amber
                      : Icons.close,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.message,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontSize: 15,
                  ),
                ),
                if (result.displayName != null)
                  Text(
                    '${result.memberCode ?? ''} · ${result.displayName} · ${result.categoryName ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
