import 'package:drift/drift.dart';

import '../attendance/meal_sessions.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'guest_meal_attendance.dart';
import 'guest_visits.dart';

class GuestAttendanceCorrections extends Table {
  TextColumn get id => text()();

  TextColumn get action => text()();

  TextColumn get targetAttendanceId =>
      text().nullable().references(GuestMealAttendance, #id)();

  TextColumn get guestVisitId =>
      text().references(GuestVisits, #id)();

  TextColumn get mealSessionId =>
      text().references(MealSessions, #id)();

  TextColumn get originalSnapshotJson => text().nullable()();

  TextColumn get correctedSnapshotJson => text()();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get correctedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get correctedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
