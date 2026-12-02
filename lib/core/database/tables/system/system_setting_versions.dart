import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'system_settings.dart';

class SystemSettingVersions extends Table {
  TextColumn get id => text()();

  TextColumn get settingId =>
      text().references(SystemSettings, #id)();

  TextColumn get settingKey => text()();

  IntColumn get version => integer()();

  TextColumn get previousValue => text().nullable()();

  TextColumn get newValue => text()();

  TextColumn get reason => text().nullable()();

  TextColumn get changedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get changedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
