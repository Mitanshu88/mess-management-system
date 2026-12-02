import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory_models.dart';

final inventoryRepositoryProvider =
    FutureProvider<InventoryRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return InventoryRepository(db);
});

final inventoryItemsViewProvider =
    FutureProvider<List<InventoryItemView>>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.listInventoryItemsView();
});

final inventoryBatchesViewProvider =
    FutureProvider<List<InventoryBatchView>>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.listBatchesView();
});

final stockLedgerViewProvider =
    FutureProvider<List<StockLedgerView>>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.listStockLedgerView();
});

final inventoryValuationProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getTotalStockValuationPaise();
});
