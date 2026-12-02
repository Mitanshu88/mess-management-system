import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'dishes.dart';

class Recipes extends Table {
  TextColumn get id => text()();

  TextColumn get dishId =>
      text().references(Dishes, #id)();

  IntColumn get versionNumber => integer()();

  IntColumn get servingQtyScaled => integer()();

  IntColumn get prepTimeMinutes => integer()();

  TextColumn get instructions => text()();

  BoolColumn get isCurrent =>
      boolean().withDefault(const Constant(true))();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
