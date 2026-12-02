import 'package:drift/drift.dart';

class MealTypes extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text().unique()();

  TextColumn get defaultStartTime => text()();

  TextColumn get defaultEndTime => text()();

  IntColumn get displayOrder => integer()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
