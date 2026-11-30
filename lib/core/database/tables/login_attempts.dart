import 'package:drift/drift.dart';
import 'staff_users.dart';

class LoginAttempts extends Table {
  TextColumn get id => text()();

  TextColumn get enteredLoginId => text()();

  TextColumn get normalizedLoginId => text()();

  TextColumn get userId =>
      text().nullable().references(StaffUsers, #id)();

  TextColumn get attemptStatus => text()();

  TextColumn get failureReason => text().nullable()();

  TextColumn get deviceIdentifier => text().nullable()();

  DateTimeColumn get attemptedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
