import 'package:drift/drift.dart';

import 'user_roles.dart';

class StaffUsers extends Table {
  TextColumn get id => text()();

  // Legacy identifier retained for database compatibility.
  TextColumn get employeeCode => text().unique()();

  TextColumn get loginId => text().nullable()();

  TextColumn get loginIdNormalized => text().nullable()();

  TextColumn get passwordHash => text()();

  TextColumn get fullName => text()();

  TextColumn get roleId =>
      text().references(UserRoles, #id)();

  TextColumn get mobileNumber => text().nullable()();

  TextColumn get email => text().nullable()();

  TextColumn get accountStatus =>
      text().withDefault(const Constant('ACTIVE'))();

  BoolColumn get mustChangePassword =>
      boolean().withDefault(const Constant(true))();

  TextColumn get createdBy => text().nullable()();

  // Legacy fields retained until a later cleanup migration.
  IntColumn get failedLoginAttempts =>
      integer().withDefault(const Constant(0))();

  TextColumn get preferredLanguage =>
      text().withDefault(const Constant('en'))();

  DateTimeColumn get lastLoginAt => dateTime().nullable()();

  DateTimeColumn get passwordChangedAt => dateTime().nullable()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
