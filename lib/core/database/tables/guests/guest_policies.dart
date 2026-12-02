import 'package:drift/drift.dart';

import '../staff_users.dart';

class GuestPolicies extends Table {
  TextColumn get id => text()();

  IntColumn get maxDailyGuestsPerMember => integer()();

  IntColumn get maxDailyTotalGuests => integer()();

  TextColumn get effectiveFromDate => text().unique()();

  TextColumn get updatedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
