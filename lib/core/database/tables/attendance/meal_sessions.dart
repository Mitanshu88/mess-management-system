import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'meal_types.dart';

class MealSessions extends Table {
  TextColumn get id => text()();

  TextColumn get sessionDate => text()();

  TextColumn get mealTypeId =>
      text().references(MealTypes, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('OPEN'))();

  TextColumn get openedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get openedAt => dateTime()();

  TextColumn get closedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get closedAt => dateTime().nullable()();

  TextColumn get reopenedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get reopenedAt => dateTime().nullable()();

  TextColumn get reopenReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
