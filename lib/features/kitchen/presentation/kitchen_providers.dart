import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/kitchen_repository.dart';
import '../domain/kitchen_models.dart';

final kitchenRepositoryProvider =
    FutureProvider<KitchenRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return KitchenRepository(db);
});

final dishCategoriesProvider = FutureProvider<List<DishCategory>>((ref) async {
  final repo = await ref.watch(kitchenRepositoryProvider.future);
  return repo.listDishCategories();
});

final dishesListProvider = FutureProvider<List<DishView>>((ref) async {
  final repo = await ref.watch(kitchenRepositoryProvider.future);
  return repo.listDishes();
});

final kitchenRequisitionsProvider =
    FutureProvider<List<KitchenRequisitionView>>((ref) async {
  final repo = await ref.watch(kitchenRepositoryProvider.future);
  return repo.listKitchenRequisitions();
});
