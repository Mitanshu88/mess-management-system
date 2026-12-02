import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'dishes.dart';
import 'meal_preparations.dart';

class MealLeftovers extends Table {
  TextColumn get id => text()();

  TextColumn get preparationId =>
      text().references(MealPreparations, #id)();

  TextColumn get dishId =>
      text().references(Dishes, #id)();

  IntColumn get leftoverQtyScaled => integer()();

  TextColumn get disposition => text()();

  TextColumn get recordedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
