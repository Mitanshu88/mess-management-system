import 'package:drift/drift.dart';

import 'inventory_items.dart';
import 'stock_requisitions.dart';

class StockRequisitionItems extends Table {
  TextColumn get id => text()();

  TextColumn get requisitionId =>
      text().references(StockRequisitions, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  IntColumn get requestedQtyScaled => integer()();

  IntColumn get issuedQtyScaled =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
