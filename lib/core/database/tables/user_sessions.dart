import 'package:drift/drift.dart';
import 'staff_users.dart';

class UserSessions extends Table {
  TextColumn get id => text()();

  TextColumn get userId =>
      text().references(StaffUsers, #id)();

  TextColumn get sessionTokenHash => text().unique()();

  TextColumn get deviceIdentifier => text().nullable()();

  TextColumn get deviceName => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get lastActivityAt => dateTime()();

  DateTimeColumn get expiresAt => dateTime()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get revokedAt => dateTime().nullable()();

  TextColumn get revokedReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
