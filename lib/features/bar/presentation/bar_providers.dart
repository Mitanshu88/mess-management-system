import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/bar_repository.dart';
import '../domain/bar_models.dart';

final barRepositoryProvider = FutureProvider<BarRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return BarRepository(db);
});

final barItemsViewProvider = FutureProvider<List<BarItemView>>((ref) async {
  final repo = await ref.watch(barRepositoryProvider.future);
  return repo.listBarItemsView();
});

final barSalesViewProvider = FutureProvider<List<BarSaleView>>((ref) async {
  final repo = await ref.watch(barRepositoryProvider.future);
  return repo.listBarSalesView();
});
