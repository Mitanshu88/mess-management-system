import 'package:drift/drift.dart';

import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'inventory_items.dart';
import 'stock_ledger.dart';
import 'stock_requisition_items.dart';
import 'stock_requisitions.dart';
import 'storage_locations.dart';
import 'suppliers.dart';

class StockIssues extends Table {
  TextColumn get id => text()();

  TextColumn get issueNo => text().unique()();

  TextColumn get requisitionId =>
      text().references(StockRequisitions, #id)();

  TextColumn get fromLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get issuedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get issuedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockIssueItems extends Table {
  TextColumn get id => text()();

  TextColumn get stockIssueId => text().references(StockIssues, #id)();

  TextColumn get requisitionItemId =>
      text().references(StockRequisitionItems, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get issuedQtyScaled => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockTransfers extends Table {
  TextColumn get id => text()();

  TextColumn get transferNo => text().unique()();

  TextColumn get fromLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get toLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('DISPATCHED'))();

  TextColumn get dispatchedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get dispatchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockTransferItems extends Table {
  TextColumn get id => text()();

  TextColumn get stockTransferId =>
      text().references(StockTransfers, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get dispatchedQtyScaled => integer()();

  IntColumn get receivedQtyScaled =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class StockTransferBatchAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get transferItemId =>
      text().references(StockTransferItems, #id)();

  TextColumn get sourceBatchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get allocatedQtyScaled => integer()();

  IntColumn get unitCostPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockTransferReceipts extends Table {
  TextColumn get id => text()();

  TextColumn get receiptNo => text().unique()();

  TextColumn get stockTransferId =>
      text().references(StockTransfers, #id)();

  TextColumn get receivedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get receivedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockTransferReceiptItems extends Table {
  TextColumn get id => text()();

  TextColumn get transferReceiptId =>
      text().references(StockTransferReceipts, #id)();

  TextColumn get transferItemId =>
      text().references(StockTransferItems, #id)();

  TextColumn get sourceBatchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get acceptedQtyScaled => integer()();

  IntColumn get damagedQtyScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get rejectedQtyScaled =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class StockReturns extends Table {
  TextColumn get id => text()();

  TextColumn get returnNo => text().unique()();

  TextColumn get fromLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get toLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get reason => text()();

  TextColumn get returnedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get returnedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockReturnItems extends Table {
  TextColumn get id => text()();

  TextColumn get stockReturnId =>
      text().references(StockReturns, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get returnedQtyScaled => integer()();

  TextColumn get conditionStatus => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierReturns extends Table {
  TextColumn get id => text()();

  TextColumn get returnNo => text().unique()();

  TextColumn get supplierId => text().references(Suppliers, #id)();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierReturnItems extends Table {
  TextColumn get id => text()();

  TextColumn get supplierReturnId =>
      text().references(SupplierReturns, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get returnedQtyScaled => integer()();

  IntColumn get unitCostPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockAdjustments extends Table {
  TextColumn get id => text()();

  TextColumn get adjustmentNo => text().unique()();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockAdjustmentItems extends Table {
  TextColumn get id => text()();

  TextColumn get stockAdjustmentId =>
      text().references(StockAdjustments, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  TextColumn get direction => text()();

  IntColumn get qtyScaled => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class PhysicalStockCounts extends Table {
  TextColumn get id => text()();

  TextColumn get countNo => text().unique()();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get countDate => text()();

  TextColumn get status =>
      text().withDefault(const Constant('OPEN'))();

  TextColumn get countedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get countedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PhysicalStockCountItems extends Table {
  TextColumn get id => text()();

  TextColumn get physicalStockCountId =>
      text().references(PhysicalStockCounts, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get systemQtyScaled => integer()();

  IntColumn get countedQtyScaled => integer()();

  IntColumn get varianceScaled => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class InventoryWastage extends Table {
  TextColumn get id => text()();

  TextColumn get wastageNo => text().unique()();

  TextColumn get locationId =>
      text().references(StorageLocations, #id)();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get recordedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class InventoryWastageItems extends Table {
  TextColumn get id => text()();

  TextColumn get inventoryWastageId =>
      text().references(InventoryWastage, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get qtyScaled => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class InventoryAlerts extends Table {
  TextColumn get id => text()();

  TextColumn get alertType => text()();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get batchId =>
      text().nullable().references(InventoryBatches, #id)();

  BoolColumn get isResolved =>
      boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get resolvedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
