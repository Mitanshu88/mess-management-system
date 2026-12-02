import 'package:drift/drift.dart';

import '../staff_users.dart';

class SystemSettings extends Table {
  TextColumn get id => text()();

  TextColumn get settingKey => text().unique()();

  TextColumn get category => text()();

  TextColumn get settingValue => text()();

  TextColumn get valueType => text()();

  IntColumn get version => integer().withDefault(const Constant(1))();

  TextColumn get description => text().nullable()();

  TextColumn get updatedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
