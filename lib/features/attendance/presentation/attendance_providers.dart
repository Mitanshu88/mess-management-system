import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/attendance_repository.dart';
import '../domain/attendance_models.dart';

final attendanceRepositoryProvider =
    FutureProvider<AttendanceRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return AttendanceRepository(db);
});

final dailyAttendanceDashboardProvider =
    FutureProvider.family<DailyAttendanceDashboard, String>(
  (ref, sessionDate) async {
    final repo = await ref.watch(attendanceRepositoryProvider.future);
    return repo.getDailyDashboard(sessionDate);
  },
);

final memberAttendanceListProvider =
    FutureProvider.family<List<MemberAttendanceView>, String>(
  (ref, sessionDate) async {
    final repo = await ref.watch(attendanceRepositoryProvider.future);
    return repo.listMemberAttendance(
      startDate: sessionDate,
      endDate: sessionDate,
    );
  },
);
