import 'package:drift/drift.dart';

class Units extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text().unique()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
