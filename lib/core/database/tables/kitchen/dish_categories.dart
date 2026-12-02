import 'package:drift/drift.dart';

class DishCategories extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().unique()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
