import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'dish_categories.dart';

class Dishes extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text()();

  TextColumn get categoryId =>
      text().references(DishCategories, #id)();

  IntColumn get defaultServingQtyScaled => integer()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
