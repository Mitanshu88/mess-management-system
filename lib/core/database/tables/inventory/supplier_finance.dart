import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'goods_receipts.dart';
import 'inventory_items.dart';
import 'purchase_orders.dart';
import 'suppliers.dart';

class SupplierInvoices extends Table {
  TextColumn get id => text()();

  TextColumn get invoiceNo => text()();

  TextColumn get supplierId => text().references(Suppliers, #id)();

  TextColumn get goodsReceiptId =>
      text().nullable().references(GoodsReceipts, #id)();

  TextColumn get invoiceDate => text()();

  TextColumn get dueDate => text()();

  IntColumn get totalAmountPaise => integer()();

  IntColumn get paidAmountPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get status =>
      text().withDefault(const Constant('POSTED'))();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierInvoiceLines extends Table {
  TextColumn get id => text()();

  TextColumn get supplierInvoiceId =>
      text().references(SupplierInvoices, #id)();

  TextColumn get poItemId =>
      text().nullable().references(PurchaseOrderItems, #id)();

  TextColumn get grnItemId =>
      text().nullable().references(GoodsReceiptItems, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get qtyScaled => integer()();

  IntColumn get unitPricePaise => integer()();

  IntColumn get taxAmountPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get lineTotalPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierPayments extends Table {
  TextColumn get id => text()();

  TextColumn get paymentNo => text().unique()();

  TextColumn get supplierId => text().references(Suppliers, #id)();

  TextColumn get paymentMethodCode => text()();

  TextColumn get paymentDate => text()();

  IntColumn get amountPaise => integer()();

  TextColumn get referenceNo => text().nullable()();

  TextColumn get status =>
      text().withDefault(const Constant('POSTED'))();

  TextColumn get paidBy => text().references(StaffUsers, #id)();

  DateTimeColumn get paidAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SupplierPaymentAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get supplierPaymentId =>
      text().references(SupplierPayments, #id)();

  TextColumn get supplierInvoiceId =>
      text().references(SupplierInvoices, #id)();

  IntColumn get allocatedPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
