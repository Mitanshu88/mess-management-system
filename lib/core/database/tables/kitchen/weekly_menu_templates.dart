import 'package:drift/drift.dart';

import '../staff_users.dart';

class WeeklyMenuTemplates extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().unique()();

  TextColumn get description => text().nullable()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
