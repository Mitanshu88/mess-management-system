import 'package:drift/drift.dart';

import '../staff_users.dart';

class PasswordHistory extends Table {
  TextColumn get id => text()();

  TextColumn get userId => text().references(StaffUsers, #id)();

  TextColumn get passwordHash => text()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
