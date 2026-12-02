import 'package:drift/drift.dart';

import '../members/member_categories.dart';
import '../members/member_qr_credentials.dart';
import '../members/members.dart';
import '../staff_users.dart';
import 'meal_sessions.dart';

class MemberMealAttendance extends Table {
  TextColumn get id => text()();

  TextColumn get mealSessionId =>
      text().references(MealSessions, #id)();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get memberCategoryIdSnapshot =>
      text().references(MemberCategories, #id)();

  IntColumn get appliedRatePaise => integer()();

  TextColumn get qrCredentialId =>
      text().nullable().references(MemberQrCredentials, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('VALID'))();

  TextColumn get voidReason => text().nullable()();

  TextColumn get recordedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
