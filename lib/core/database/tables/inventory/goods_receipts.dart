import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'inventory_items.dart';
import 'purchase_orders.dart';
import 'storage_locations.dart';

class GoodsReceipts extends Table {
  TextColumn get id => text()();

  TextColumn get grnNumber => text().unique()();

  TextColumn get purchaseOrderId =>
      text().references(PurchaseOrders, #id)();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get receivedDate => text()();

  TextColumn get status =>
      text().withDefault(const Constant('PENDING_INSPECTION'))();

  TextColumn get receivedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class GoodsReceiptItems extends Table {
  TextColumn get id => text()();

  TextColumn get goodsReceiptId =>
      text().references(GoodsReceipts, #id)();

  TextColumn get poItemId =>
      text().references(PurchaseOrderItems, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get deliveredQtyScaled => integer()();

  IntColumn get acceptedQtyScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get damagedQtyScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get rejectedQtyScaled =>
      integer().withDefault(const Constant(0))();

  TextColumn get batchNumber => text()();

  TextColumn get expiryDate => text().nullable()();

  IntColumn get unitCostPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class QualityInspections extends Table {
  TextColumn get id => text()();

  TextColumn get inspectionNo => text().unique()();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text()();

  TextColumn get status => text()();

  TextColumn get remarks => text().nullable()();

  TextColumn get inspectedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get inspectedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class QualityInspectionItems extends Table {
  TextColumn get id => text()();

  TextColumn get qualityInspectionId =>
      text().references(QualityInspections, #id)();

  TextColumn get sourceItemId => text()();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get inspectedQtyScaled => integer()();

  IntColumn get acceptedQtyScaled => integer()();

  IntColumn get damagedQtyScaled => integer()();

  IntColumn get rejectedQtyScaled => integer()();

  TextColumn get remarks => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
