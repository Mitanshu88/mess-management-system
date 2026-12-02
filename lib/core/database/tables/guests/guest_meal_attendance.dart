import 'package:drift/drift.dart';

import '../attendance/meal_sessions.dart';
import '../staff_users.dart';
import 'guest_qr_credentials.dart';
import 'guest_visits.dart';

class GuestMealAttendance extends Table {
  TextColumn get id => text()();

  TextColumn get guestVisitId =>
      text().references(GuestVisits, #id)();

  TextColumn get mealSessionId =>
      text().references(MealSessions, #id)();

  TextColumn get attendanceDate => text()();

  IntColumn get appliedRatePaise => integer()();

  TextColumn get qrCredentialId =>
      text().nullable().references(GuestQrCredentials, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('VALID'))();

  TextColumn get voidReason => text().nullable()();

  TextColumn get recordedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
