import 'package:drift/drift.dart';

import '../inventory/inventory_items.dart';
import '../inventory/units.dart';
import '../members/member_categories.dart';
import '../staff_users.dart';

class BarCategories extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().unique()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class BarItems extends Table {
  TextColumn get id => text()();

  TextColumn get itemCode => text().unique()();

  TextColumn get name => text()();

  TextColumn get categoryId =>
      text().references(BarCategories, #id)();

  TextColumn get inventoryItemId =>
      text().unique().references(InventoryItems, #id)();

  TextColumn get baseUnitId => text().references(Units, #id)();

  BoolColumn get isReusableOnReversal =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get requiresInspectionOnReversal =>
      boolean().withDefault(const Constant(true))();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarItemPrices extends Table {
  TextColumn get id => text()();

  TextColumn get barItemId => text().references(BarItems, #id)();

  IntColumn get sellingPricePaise => integer()();

  TextColumn get effectiveFromDate => text()();

  TextColumn get effectiveToDate => text().nullable()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarEligibilityRules extends Table {
  TextColumn get id => text()();

  TextColumn get memberCategoryId =>
      text().unique().references(MemberCategories, #id)();

  BoolColumn get isEligible =>
      boolean().withDefault(const Constant(true))();

  IntColumn get maxOutstandingPaise => integer()();

  TextColumn get updatedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarComplimentaryLimits extends Table {
  TextColumn get id => text()();

  IntColumn get maxDailyComplimentaryPaise => integer()();

  IntColumn get maxMonthlyComplimentaryPaise => integer()();

  TextColumn get effectiveFromDate => text().unique()();

  TextColumn get updatedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
