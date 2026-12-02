import 'package:drift/drift.dart';

class MemberCategories extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text().unique()();

  TextColumn get description => text().nullable()();

  IntColumn get fixedMonthlyChargePaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get zeroAttendancePolicy =>
      text().withDefault(const Constant('CHARGE_FIXED_ONLY'))();

  IntColumn get minimumChargePaise =>
      integer().withDefault(const Constant(0))();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
