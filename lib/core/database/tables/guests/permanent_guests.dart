import 'package:drift/drift.dart';

import '../members/members.dart';
import '../staff_users.dart';

class PermanentGuests extends Table {
  TextColumn get id => text()();

  TextColumn get guestCode => text().unique()();

  TextColumn get fullName => text()();

  TextColumn get mobileNumber => text()();

  TextColumn get defaultSponsorMemberId =>
      text().nullable().references(Members, #id)();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
