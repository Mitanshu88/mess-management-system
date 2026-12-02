import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'inventory_items.dart';

class Suppliers extends Table {
  TextColumn get id => text()();

  TextColumn get supplierCode => text().unique()();

  TextColumn get name => text()();

  TextColumn get mobileNumber => text()();

  TextColumn get email => text().nullable()();

  TextColumn get address => text().nullable()();

  TextColumn get gstNumber => text().nullable()();

  IntColumn get paymentTermsDays =>
      integer().withDefault(const Constant(0))();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierItems extends Table {
  TextColumn get id => text()();

  TextColumn get supplierId => text().references(Suppliers, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get supplierSku => text().nullable()();

  BoolColumn get isPreferred =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierPriceHistory extends Table {
  TextColumn get id => text()();

  TextColumn get supplierItemId =>
      text().references(SupplierItems, #id)();

  IntColumn get unitPricePaise => integer()();

  TextColumn get effectiveFromDate => text()();

  TextColumn get effectiveToDate => text().nullable()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
