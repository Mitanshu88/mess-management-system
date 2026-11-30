import 'package:drift/drift.dart';

class Departments extends Table {
  TextColumn get id => text()();

  TextColumn get departmentCode => text().unique()();

  TextColumn get departmentName => text().unique()();

  TextColumn get description => text().nullable()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
