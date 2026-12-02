import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'goods_receipts.dart';
import 'inventory_items.dart';
import 'storage_locations.dart';

class InventoryBatches extends Table {
  TextColumn get id => text()();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get grnItemId =>
      text().nullable().references(GoodsReceiptItems, #id)();

  TextColumn get parentBatchId =>
      text().nullable().references(InventoryBatches, #id)();

  TextColumn get batchNumber => text()();

  TextColumn get expiryDate => text().nullable()();

  TextColumn get batchStatus =>
      text().withDefault(const Constant('AVAILABLE'))();

  IntColumn get receivedQtyScaled => integer()();

  IntColumn get remainingQtyScaled => integer()();

  IntColumn get unitCostPaise => integer()();

  DateTimeColumn get receivedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockLedger extends Table {
  TextColumn get id => text()();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  TextColumn get movementType => text()();

  IntColumn get quantityDeltaScaled => integer()();

  IntColumn get batchBalanceAfterScaled => integer()();

  IntColumn get unitCostPaise => integer()();

  IntColumn get totalCostPaise => integer()();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockFifoAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get stockLedgerId =>
      text().references(StockLedger, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get allocatedQtyScaled => integer()();

  IntColumn get unitCostPaise => integer()();

  IntColumn get totalCostPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
