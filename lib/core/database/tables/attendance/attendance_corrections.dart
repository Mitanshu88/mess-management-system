import 'package:drift/drift.dart';

import '../members/members.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'meal_sessions.dart';
import 'member_meal_attendance.dart';

class AttendanceCorrections extends Table {
  TextColumn get id => text()();

  TextColumn get action => text()();

  TextColumn get targetAttendanceId =>
      text().nullable().references(MemberMealAttendance, #id)();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get mealSessionId =>
      text().references(MealSessions, #id)();

  TextColumn get newMealSessionId =>
      text().nullable().references(MealSessions, #id)();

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
