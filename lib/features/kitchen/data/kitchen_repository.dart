import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/sequence_service.dart';
import '../../inventory/data/inventory_repository.dart';
import '../domain/kitchen_models.dart';

class KitchenRepository {
  KitchenRepository(
    this._db, {
    AuditService? auditService,
    SequenceService? sequenceService,
    InventoryRepository? inventoryRepository,
  })  : _audit = auditService ?? AuditService(_db),
        _sequences = sequenceService ?? SequenceService(_db),
        _inventory = inventoryRepository ?? InventoryRepository(_db);

  final AppDatabase _db;
  final AuditService _audit;
  final SequenceService _sequences;
  final InventoryRepository _inventory;

  static const _uuid = Uuid();

  Future<List<DishCategory>> listDishCategories() async {
    return (_db.select(_db.dishCategories)
          ..where((c) => c.isActive.equals(true))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
  }

  Future<List<InventoryItem>> listInventoryItems() async {
    return (_db.select(_db.inventoryItems)
          ..where((i) => i.isActive.equals(true))
          ..orderBy([(i) => OrderingTerm.asc(i.name)]))
        .get();
  }

  Future<List<Unit>> listUnits() async {
    return (_db.select(_db.units)
          ..where((u) => u.isActive.equals(true))
          ..orderBy([(u) => OrderingTerm.asc(u.code)]))
        .get();
  }

  Future<String> createDishWithRecipe({
    required String createdByUserId,
    required String name,
    required String categoryId,
    required int servingQtyScaled,
    required int prepTimeMinutes,
    required String instructions,
    required List<RecipeIngredientInput> ingredients,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Dish name is required.');
    if (servingQtyScaled <= 0) {
      throw ArgumentError('Serving quantity must be greater than zero.');
    }

    final dishId = _uuid.v4();
    final recipeId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final code = await _sequences.nextCode('DISH', defaultPadLength: 4);

      await _db.into(_db.dishes).insert(
            DishesCompanion.insert(
              id: dishId,
              code: code,
              name: name.trim(),
              categoryId: categoryId,
              defaultServingQtyScaled: servingQtyScaled,
              createdBy: createdByUserId,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _db.into(_db.recipes).insert(
            RecipesCompanion.insert(
              id: recipeId,
              dishId: dishId,
              versionNumber: 1,
              servingQtyScaled: servingQtyScaled,
              prepTimeMinutes: prepTimeMinutes,
              instructions: instructions.trim(),
              createdBy: createdByUserId,
              createdAt: now,
            ),
          );

      for (final ing in ingredients) {
        await _db.into(_db.recipeIngredients).insert(
              RecipeIngredientsCompanion.insert(
                id: _uuid.v4(),
                recipeId: recipeId,
                inventoryItemId: ing.inventoryItemId,
                unitId: ing.unitId,
                quantityScaled: ing.quantityScaled,
                isOptional: Value(ing.isOptional),
              ),
            );
      }

      await _audit.logEvent(
        eventType: 'DISH_CREATED',
        entityType: 'DISH',
        entityId: dishId,
        actorUserId: createdByUserId,
        summary: 'Created dish $code (${name.trim()}) with recipe v1.',
        createdAt: now,
      );
    });

    return dishId;
  }

  Future<String> createNewRecipeVersion({
    required String createdByUserId,
    required String dishId,
    required int servingQtyScaled,
    required int prepTimeMinutes,
    required String instructions,
    required List<RecipeIngredientInput> ingredients,
  }) async {
    if (servingQtyScaled <= 0) {
      throw ArgumentError('Serving quantity must be greater than zero.');
    }

    final newRecipeId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final dish = await (_db.select(_db.dishes)
            ..where((d) => d.id.equals(dishId)))
          .getSingleOrNull();
      if (dish == null) throw StateError('Dish not found.');

      final latest = await (_db.select(_db.recipes)
            ..where((r) => r.dishId.equals(dishId))
            ..orderBy([(r) => OrderingTerm.desc(r.versionNumber)])
            ..limit(1))
          .getSingleOrNull();
      final nextVersion = (latest?.versionNumber ?? 0) + 1;

      await (_db.update(_db.recipes)
            ..where((r) => r.dishId.equals(dishId) & r.isCurrent.equals(true)))
          .write(const RecipesCompanion(isCurrent: Value(false)));

      await _db.into(_db.recipes).insert(
            RecipesCompanion.insert(
              id: newRecipeId,
              dishId: dishId,
              versionNumber: nextVersion,
              servingQtyScaled: servingQtyScaled,
              prepTimeMinutes: prepTimeMinutes,
              instructions: instructions.trim(),
              createdBy: createdByUserId,
              createdAt: now,
            ),
          );

      for (final ing in ingredients) {
        await _db.into(_db.recipeIngredients).insert(
              RecipeIngredientsCompanion.insert(
                id: _uuid.v4(),
                recipeId: newRecipeId,
                inventoryItemId: ing.inventoryItemId,
                unitId: ing.unitId,
                quantityScaled: ing.quantityScaled,
                isOptional: Value(ing.isOptional),
              ),
            );
      }

      await _audit.logEvent(
        eventType: 'RECIPE_VERSION_CREATED',
        entityType: 'RECIPE',
        entityId: newRecipeId,
        actorUserId: createdByUserId,
        summary: 'Created recipe v$nextVersion for ${dish.code}.',
        createdAt: now,
      );
    });

    return newRecipeId;
  }

  Future<List<DishView>> listDishes() async {
    final dishes = await (_db.select(_db.dishes)
          ..orderBy([(d) => OrderingTerm.asc(d.name)]))
        .get();
    final cats = await _db.select(_db.dishCategories).get();
    final catMap = {for (final c in cats) c.id: c.name};
    final currentRecipes = await (_db.select(_db.recipes)
          ..where((r) => r.isCurrent.equals(true)))
        .get();
    final recipeMap = {for (final r in currentRecipes) r.dishId: r};

    return dishes.map((d) {
      final rec = recipeMap[d.id];
      return DishView(
        id: d.id,
        code: d.code,
        name: d.name,
        categoryName: catMap[d.categoryId] ?? '',
        defaultServingQtyScaled: d.defaultServingQtyScaled,
        currentRecipeId: rec?.id ?? '',
        currentRecipeVersion: rec?.versionNumber ?? 1,
        isActive: d.isActive,
      );
    }).toList();
  }

  Future<String> createWeeklyTemplate({
    required String createdByUserId,
    required String name,
    String? description,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.weeklyMenuTemplates).insert(
          WeeklyMenuTemplatesCompanion.insert(
            id: id,
            name: name.trim(),
            description: Value(description?.trim()),
            createdBy: createdByUserId,
            createdAt: DateTime.now().toUtc(),
          ),
        );
    return id;
  }

  Future<void> addWeeklyTemplateItem({
    required String templateId,
    required int dayOfWeek,
    required String mealTypeId,
    required String dishId,
    required String recipeId,
  }) async {
    await _db.into(_db.weeklyMenuTemplateItems).insert(
          WeeklyMenuTemplateItemsCompanion.insert(
            id: _uuid.v4(),
            templateId: templateId,
            dayOfWeek: dayOfWeek,
            mealTypeId: mealTypeId,
            dishId: dishId,
            recipeId: recipeId,
          ),
        );
  }

  Future<void> applyWeeklyTemplateToDate({
    required String templateId,
    required String menuDate,
    required String actorUserId,
  }) async {
    final dt = DateTime.parse(menuDate);
    final dayOfWeek = dt.weekday; // 1 = Monday .. 7 = Sunday
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final templateItems = await (_db.select(_db.weeklyMenuTemplateItems)
            ..where((i) =>
                i.templateId.equals(templateId) &
                i.dayOfWeek.equals(dayOfWeek)))
          .get();

      final mealTypeIds = templateItems.map((i) => i.mealTypeId).toSet();
      for (final mealTypeId in mealTypeIds) {
        var menu = await (_db.select(_db.dailyMenus)
              ..where((m) =>
                  m.menuDate.equals(menuDate) &
                  m.mealTypeId.equals(mealTypeId)))
            .getSingleOrNull();

        final String menuId;
        if (menu == null) {
          menuId = _uuid.v4();
          await _db.into(_db.dailyMenus).insert(
                DailyMenusCompanion.insert(
                  id: menuId,
                  menuDate: menuDate,
                  mealTypeId: mealTypeId,
                  sourceTemplateId: Value(templateId),
                  createdBy: actorUserId,
                  createdAt: now,
                ),
              );
        } else {
          menuId = menu.id;
        }

        final mealItems =
            templateItems.where((i) => i.mealTypeId == mealTypeId);
        for (final item in mealItems) {
          await _db.into(_db.dailyMenuItems).insert(
                DailyMenuItemsCompanion.insert(
                  id: _uuid.v4(),
                  dailyMenuId: menuId,
                  dishId: item.dishId,
                  recipeId: item.recipeId,
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }
    });
  }

  Future<void> setDailyMenuItem({
    required String menuDate,
    required String mealTypeId,
    required String dishId,
    required String recipeId,
    required String actorUserId,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      var menu = await (_db.select(_db.dailyMenus)
            ..where((m) =>
                m.menuDate.equals(menuDate) & m.mealTypeId.equals(mealTypeId)))
          .getSingleOrNull();

      final String menuId;
      if (menu == null) {
        menuId = _uuid.v4();
        await _db.into(_db.dailyMenus).insert(
              DailyMenusCompanion.insert(
                id: menuId,
                menuDate: menuDate,
                mealTypeId: mealTypeId,
                createdBy: actorUserId,
                createdAt: now,
              ),
            );
      } else {
        menuId = menu.id;
      }

      await _db.into(_db.dailyMenuItems).insert(
            DailyMenuItemsCompanion.insert(
              id: _uuid.v4(),
              dailyMenuId: menuId,
              dishId: dishId,
              recipeId: recipeId,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  Future<List<DailyMenuItemView>> getDailyMenuItems({
    required String menuDate,
    required String mealTypeId,
  }) async {
    final menu = await (_db.select(_db.dailyMenus)
          ..where((m) =>
              m.menuDate.equals(menuDate) & m.mealTypeId.equals(mealTypeId)))
        .getSingleOrNull();
    if (menu == null) return [];

    final items = await (_db.select(_db.dailyMenuItems)
          ..where((i) => i.dailyMenuId.equals(menu.id)))
        .get();
    final dishes = await _db.select(_db.dishes).get();
    final dishMap = {for (final d in dishes) d.id: d};
    final recipes = await _db.select(_db.recipes).get();
    final recipeMap = {for (final r in recipes) r.id: r};

    return items.map((i) {
      return DailyMenuItemView(
        id: i.id,
        dishId: i.dishId,
        dishName: dishMap[i.dishId]?.name ?? '',
        recipeId: i.recipeId,
        recipeVersion: recipeMap[i.recipeId]?.versionNumber ?? 1,
      );
    }).toList();
  }

  Future<String> generateEstimatedPreparation({
    required String mealSessionId,
    required int expectedHeadcount,
    required String actorUserId,
  }) async {
    if (expectedHeadcount <= 0) {
      throw ArgumentError('Expected headcount must be positive.');
    }

    final prepId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final session = await (_db.select(_db.mealSessions)
            ..where((s) => s.id.equals(mealSessionId)))
          .getSingleOrNull();
      if (session == null) throw StateError('Meal session not found.');

      final menu = await (_db.select(_db.dailyMenus)
            ..where((m) =>
                m.menuDate.equals(session.sessionDate) &
                m.mealTypeId.equals(session.mealTypeId)))
          .getSingleOrNull();
      if (menu == null) {
        throw StateError('No daily menu defined for this meal session.');
      }

      final menuItems = await (_db.select(_db.dailyMenuItems)
            ..where((i) => i.dailyMenuId.equals(menu.id)))
          .get();
      if (menuItems.isEmpty) {
        throw StateError('Daily menu has no dishes.');
      }

      await _db.into(_db.mealPreparations).insert(
            MealPreparationsCompanion.insert(
              id: prepId,
              mealSessionId: mealSessionId,
              expectedHeadcount: expectedHeadcount,
              adjustedHeadcount: expectedHeadcount,
              createdBy: actorUserId,
              createdAt: now,
            ),
          );

      for (final item in menuItems) {
        final recipe = await (_db.select(_db.recipes)
              ..where((r) => r.id.equals(item.recipeId)))
            .getSingle();
        final prepItemId = _uuid.v4();
        final plannedServingsScaled = expectedHeadcount * 10000;

        await _db.into(_db.mealPreparationItems).insert(
              MealPreparationItemsCompanion.insert(
                id: prepItemId,
                preparationId: prepId,
                dishId: item.dishId,
                recipeId: item.recipeId,
                plannedServingsScaled: plannedServingsScaled,
              ),
            );

        final recIngredients = await (_db.select(_db.recipeIngredients)
              ..where((ri) => ri.recipeId.equals(recipe.id)))
            .get();

        for (final ri in recIngredients) {
          final estimatedScaled =
              (ri.quantityScaled * plannedServingsScaled) ~/
                  recipe.servingQtyScaled;

          await _db.into(_db.mealPreparationIngredients).insert(
                MealPreparationIngredientsCompanion.insert(
                  id: _uuid.v4(),
                  preparationItemId: prepItemId,
                  recipeIngredientId: Value(ri.id),
                  inventoryItemId: ri.inventoryItemId,
                  unitId: ri.unitId,
                  estimatedQtyScaled: estimatedScaled,
                  adjustedQtyScaled: estimatedScaled,
                ),
              );
        }
      }
    });

    return prepId;
  }

  Future<void> adjustPreparationIngredient({
    required String prepIngredientId,
    required int adjustedQtyScaled,
    String? substituteInventoryItemId,
  }) async {
    if (adjustedQtyScaled < 0) {
      throw ArgumentError('Adjusted quantity cannot be negative.');
    }
    await _db.transaction(() async {
      final row = await (_db.select(_db.mealPreparationIngredients)
            ..where((p) => p.id.equals(prepIngredientId)))
          .getSingleOrNull();
      if (row == null) throw StateError('Preparation ingredient not found.');

      final prepItem = await (_db.select(_db.mealPreparationItems)
            ..where((pi) => pi.id.equals(row.preparationItemId)))
          .getSingle();
      final prep = await (_db.select(_db.mealPreparations)
            ..where((p) => p.id.equals(prepItem.preparationId)))
          .getSingle();
      if (prep.status == 'CONFIRMED') {
        throw StateError('Cannot adjust a confirmed preparation.');
      }

      await (_db.update(_db.mealPreparationIngredients)
            ..where((p) => p.id.equals(prepIngredientId)))
          .write(
        MealPreparationIngredientsCompanion(
          adjustedQtyScaled: Value(adjustedQtyScaled),
          inventoryItemId: substituteInventoryItemId != null
              ? Value(substituteInventoryItemId)
              : const Value.absent(),
          substitutedFromItemId: substituteInventoryItemId != null
              ? Value(row.inventoryItemId)
              : const Value.absent(),
        ),
      );

      await (_db.update(_db.mealPreparations)
            ..where((p) => p.id.equals(prep.id)))
          .write(const MealPreparationsCompanion(status: Value('ADJUSTED')));
    });
  }

  Future<void> confirmPreparationConsumption({
    required String preparationId,
    required Map<String, int> actualConsumedByIngredientId,
    required String actorUserId,
    bool deductFromKitchenStock = false,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final prep = await (_db.select(_db.mealPreparations)
            ..where((p) => p.id.equals(preparationId)))
          .getSingleOrNull();
      if (prep == null) throw StateError('Preparation not found.');
      if (prep.status == 'CONFIRMED') {
        throw StateError('Preparation already confirmed.');
      }

      final kitchenLoc = await (_db.select(_db.storageLocations)
            ..where((l) => l.code.equals('KITCHEN_STORE')))
          .getSingle();

      final items = await (_db.select(_db.mealPreparationItems)
            ..where((i) => i.preparationId.equals(preparationId)))
          .get();

      for (final item in items) {
        final ings = await (_db.select(_db.mealPreparationIngredients)
              ..where((g) => g.preparationItemId.equals(item.id)))
            .get();
        for (final ing in ings) {
          final actual =
              actualConsumedByIngredientId[ing.id] ?? ing.adjustedQtyScaled;
          await (_db.update(_db.mealPreparationIngredients)
                ..where((g) => g.id.equals(ing.id)))
              .write(
            MealPreparationIngredientsCompanion(
              actualConsumedQtyScaled: Value(actual),
            ),
          );

          if (deductFromKitchenStock && actual > 0) {
            await _inventory.deductFifoStockInTx(
              inventoryItemId: ing.inventoryItemId,
              locationId: kitchenLoc.id,
              requiredQtyScaled: actual,
              movementType: 'KITCHEN_CONSUMPTION',
              sourceType: 'KITCHEN_PREP',
              sourceId: preparationId,
              actorUserId: actorUserId,
            );
          }
        }
      }

      await (_db.update(_db.mealPreparations)
            ..where((p) => p.id.equals(preparationId)))
          .write(
        MealPreparationsCompanion(
          status: const Value('CONFIRMED'),
          confirmedBy: Value(actorUserId),
          confirmedAt: Value(now),
        ),
      );

      await _audit.logEvent(
        eventType: 'MEAL_PREPARATION_CONFIRMED',
        entityType: 'MEAL_PREPARATION',
        entityId: preparationId,
        actorUserId: actorUserId,
        summary: 'Confirmed actual ingredient consumption for preparation.',
        createdAt: now,
      );
    });
  }

  Future<void> recordLeftover({
    required String preparationId,
    required String dishId,
    required int leftoverQtyScaled,
    required String disposition,
    required String actorUserId,
  }) async {
    await _db.into(_db.mealLeftovers).insert(
          MealLeftoversCompanion.insert(
            id: _uuid.v4(),
            preparationId: preparationId,
            dishId: dishId,
            leftoverQtyScaled: leftoverQtyScaled,
            disposition: disposition.trim(),
            recordedBy: actorUserId,
            recordedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<void> recordWastage({
    required String preparationId,
    required String dishId,
    required int wastageQtyScaled,
    required String reason,
    required String actorUserId,
  }) async {
    await _db.into(_db.mealWastage).insert(
          MealWastageCompanion.insert(
            id: _uuid.v4(),
            preparationId: preparationId,
            dishId: dishId,
            wastageQtyScaled: wastageQtyScaled,
            reason: reason.trim(),
            recordedBy: actorUserId,
            recordedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<MealPreparationDetail?> getPreparationDetail(String preparationId) async {
    final prep = await (_db.select(_db.mealPreparations)
          ..where((p) => p.id.equals(preparationId)))
        .getSingleOrNull();
    if (prep == null) return null;

    final items = await (_db.select(_db.mealPreparationItems)
          ..where((i) => i.preparationId.equals(preparationId)))
        .get();
    final dishes = await _db.select(_db.dishes).get();
    final dishMap = {for (final d in dishes) d.id: d.name};
    final invItems = await _db.select(_db.inventoryItems).get();
    final invMap = {for (final i in invItems) i.id: i.name};
    final units = await _db.select(_db.units).get();
    final unitMap = {for (final u in units) u.id: u.code};

    final ingViews = <PreparationIngredientView>[];
    for (final item in items) {
      final ings = await (_db.select(_db.mealPreparationIngredients)
            ..where((g) => g.preparationItemId.equals(item.id)))
          .get();
      for (final g in ings) {
        ingViews.add(
          PreparationIngredientView(
            id: g.id,
            preparationItemId: item.id,
            dishName: dishMap[item.dishId] ?? '',
            inventoryItemId: g.inventoryItemId,
            inventoryItemName: invMap[g.inventoryItemId] ?? '',
            substitutedFromItemId: g.substitutedFromItemId,
            unitCode: unitMap[g.unitId] ?? '',
            estimatedQtyScaled: g.estimatedQtyScaled,
            adjustedQtyScaled: g.adjustedQtyScaled,
            actualConsumedQtyScaled: g.actualConsumedQtyScaled,
          ),
        );
      }
    }

    return MealPreparationDetail(
      id: prep.id,
      mealSessionId: prep.mealSessionId,
      status: prep.status,
      expectedHeadcount: prep.expectedHeadcount,
      adjustedHeadcount: prep.adjustedHeadcount,
      ingredients: ingViews,
    );
  }

  Future<String> createKitchenRequisition({
    required String requestedByUserId,
    required Map<String, int> itemQtyScaled,
    required String reason,
  }) async {
    if (itemQtyScaled.isEmpty) {
      throw ArgumentError('Requisition must contain at least one item.');
    }

    final reqId = _uuid.v4();
    final approvalId = _uuid.v4();
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final locs = await _db.select(_db.storageLocations).get();
      final mainLoc = locs.firstWhere((l) => l.code == 'MAIN_GROCERY');
      final kitchenLoc = locs.firstWhere((l) => l.code == 'KITCHEN_STORE');
      final reqNo = await _sequences.nextCode('REQ', defaultPadLength: 6);

      await _db.into(_db.approvalRequests).insert(
            ApprovalRequestsCompanion.insert(
              id: approvalId,
              actionType: 'STOCK_REQUISITION',
              sourceType: 'STOCK_REQUISITION',
              sourceId: reqId,
              requestedBy: requestedByUserId,
              requestedAt: now,
              requestReason: reason.trim(),
            ),
          );

      await _db.into(_db.stockRequisitions).insert(
            StockRequisitionsCompanion.insert(
              id: reqId,
              requisitionNo: reqNo,
              requestingDepartment: 'KITCHEN',
              fromLocationId: mainLoc.id,
              toLocationId: kitchenLoc.id,
              approvalRequestId: Value(approvalId),
              requestedBy: requestedByUserId,
              requestedAt: now,
            ),
          );

      for (final entry in itemQtyScaled.entries) {
        await _db.into(_db.stockRequisitionItems).insert(
              StockRequisitionItemsCompanion.insert(
                id: _uuid.v4(),
                requisitionId: reqId,
                inventoryItemId: entry.key,
                requestedQtyScaled: entry.value,
              ),
            );
      }

      await _audit.logEvent(
        eventType: 'KITCHEN_REQUISITION_CREATED',
        entityType: 'STOCK_REQUISITION',
        entityId: reqId,
        actorUserId: requestedByUserId,
        summary: 'Created kitchen requisition $reqNo.',
        reason: reason.trim(),
        createdAt: now,
      );
    });

    return reqId;
  }

  Future<List<KitchenRequisitionView>> listKitchenRequisitions() async {
    final reqs = await (_db.select(_db.stockRequisitions)
          ..where((r) => r.requestingDepartment.equals('KITCHEN'))
          ..orderBy([(r) => OrderingTerm.desc(r.requestedAt)]))
        .get();
    final items = await _db.select(_db.stockRequisitionItems).get();

    return reqs.map((r) {
      return KitchenRequisitionView(
        id: r.id,
        requisitionNo: r.requisitionNo,
        status: r.status,
        itemCount: items.where((i) => i.requisitionId == r.id).length,
        requestedAt: r.requestedAt,
      );
    }).toList();
  }
}
