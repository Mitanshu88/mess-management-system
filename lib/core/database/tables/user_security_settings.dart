import 'package:drift/drift.dart';
import 'staff_users.dart';

class UserSecuritySettings extends Table {
  TextColumn get id => text()();

  TextColumn get userId =>
      text().unique().references(StaffUsers, #id)();

  IntColumn get failedAttemptCount =>
      integer().withDefault(const Constant(0))();

  DateTimeColumn get lockedUntil => dateTime().nullable()();

  DateTimeColumn get lastLoginAt => dateTime().nullable()();

  DateTimeColumn get passwordChangedAt => dateTime().nullable()();

  DateTimeColumn get passwordResetAt => dateTime().nullable()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
