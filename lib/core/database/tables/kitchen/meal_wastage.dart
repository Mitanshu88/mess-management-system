import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'dishes.dart';
import 'meal_preparations.dart';

class MealWastage extends Table {
  TextColumn get id => text()();

  TextColumn get preparationId =>
      text().references(MealPreparations, #id)();

  TextColumn get dishId =>
      text().references(Dishes, #id)();

  IntColumn get wastageQtyScaled => integer()();

  TextColumn get reason => text()();

  TextColumn get recordedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
