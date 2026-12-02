import 'package:drift/drift.dart';

import '../members/member_categories.dart';
import '../staff_users.dart';
import 'meal_types.dart';

class MealRates extends Table {
  TextColumn get id => text()();

  TextColumn get memberCategoryId =>
      text().references(MemberCategories, #id)();

  TextColumn get mealTypeId =>
      text().references(MealTypes, #id)();

  IntColumn get memberRatePaise => integer()();

  IntColumn get guestRatePaise => integer()();

  TextColumn get effectiveFromDate => text()();

  TextColumn get effectiveToDate => text().nullable()();

  TextColumn get createdBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
