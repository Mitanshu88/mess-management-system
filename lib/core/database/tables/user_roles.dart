import 'package:drift/drift.dart';

class UserRoles extends Table {
  TextColumn get id => text()();

  TextColumn get roleCode => text().unique()();

  TextColumn get roleName => text().unique()();

  TextColumn get description => text().nullable()();

  BoolColumn get isSystemRole =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
