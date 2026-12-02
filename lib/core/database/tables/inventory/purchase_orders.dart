import 'package:drift/drift.dart';

import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'inventory_items.dart';
import 'suppliers.dart';
import 'units.dart';

class PurchaseOrders extends Table {
  TextColumn get id => text()();

  TextColumn get poNumber => text().unique()();

  TextColumn get supplierId => text().references(Suppliers, #id)();

  TextColumn get orderDate => text()();

  TextColumn get expectedDate => text().nullable()();

  TextColumn get status =>
      text().withDefault(const Constant('DRAFT'))();

  IntColumn get revisionNo =>
      integer().withDefault(const Constant(1))();

  IntColumn get totalAmountPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PurchaseOrderItems extends Table {
  TextColumn get id => text()();

  TextColumn get purchaseOrderId =>
      text().references(PurchaseOrders, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get unitId => text().references(Units, #id)();

  IntColumn get orderedQtyScaled => integer()();

  IntColumn get receivedQtyScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get unitPricePaise => integer()();

  IntColumn get lineTotalPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class PurchaseOrderRevisions extends Table {
  TextColumn get id => text()();

  TextColumn get purchaseOrderId =>
      text().references(PurchaseOrders, #id)();

  IntColumn get revisionNo => integer()();

  TextColumn get snapshotJson => text()();

  TextColumn get reason => text()();

  TextColumn get revisedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get revisedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
