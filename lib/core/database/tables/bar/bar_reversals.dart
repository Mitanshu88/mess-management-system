import 'package:drift/drift.dart';

import '../inventory/goods_receipts.dart';
import '../inventory/stock_ledger.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'bar_sales.dart';

class BarSaleBatchAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get barSaleItemId =>
      text().references(BarSaleItems, #id)();

  TextColumn get batchId =>
      text().references(InventoryBatches, #id)();

  IntColumn get allocatedQtyScaled => integer()();

  IntColumn get unitCostPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarTransactionReversals extends Table {
  TextColumn get id => text()();

  TextColumn get reversalNo => text().unique()();

  TextColumn get barSaleId => text().references(BarSales, #id)();

  TextColumn get barSaleItemId =>
      text().references(BarSaleItems, #id)();

  IntColumn get reversedQtyScaled => integer()();

  IntColumn get reversalAmountPaise => integer()();

  IntColumn get memberAccountReductionPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get directRefundPaise =>
      integer().withDefault(const Constant(0))();

  BoolColumn get restoreStock =>
      boolean().withDefault(const Constant(false))();

  TextColumn get qualityInspectionId =>
      text().nullable().references(QualityInspections, #id)();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get reversedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reversedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarCashReconciliations extends Table {
  TextColumn get id => text()();

  TextColumn get reconciliationDate => text().unique()();

  IntColumn get expectedCashPaise => integer()();

  IntColumn get actualCashPaise => integer()();

  IntColumn get variancePaise => integer()();

  TextColumn get discrepancyReason => text().nullable()();

  TextColumn get reconciledBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reconciledAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
