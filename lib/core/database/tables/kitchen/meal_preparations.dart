import 'package:drift/drift.dart';

import '../attendance/meal_sessions.dart';
import '../staff_users.dart';

class MealPreparations extends Table {
  TextColumn get id => text()();

  TextColumn get mealSessionId =>
      text().unique().references(MealSessions, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('ESTIMATED'))();

  IntColumn get expectedHeadcount => integer()();

  IntColumn get adjustedHeadcount => integer()();

  TextColumn get confirmedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get confirmedAt => dateTime().nullable()();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
