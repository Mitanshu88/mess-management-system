import 'package:drift/drift.dart';

import 'inventory_categories.dart';
import 'storage_locations.dart';
import 'units.dart';

class InventoryItems extends Table {
  TextColumn get id => text()();

  TextColumn get itemCode => text().unique()();

  TextColumn get name => text()();

  TextColumn get categoryId =>
      text().references(InventoryCategories, #id)();

  TextColumn get baseUnitId =>
      text().references(Units, #id)();

  IntColumn get minStockScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get maxStockScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get reorderLevelScaled =>
      integer().withDefault(const Constant(0))();

  TextColumn get defaultLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get barcode => text().nullable()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
