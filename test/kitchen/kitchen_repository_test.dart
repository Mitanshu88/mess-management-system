import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/features/attendance/data/attendance_repository.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/guests/data/guest_repository.dart';
import 'package:armess_app/features/kitchen/data/kitchen_repository.dart';
import 'package:armess_app/features/kitchen/domain/kitchen_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late KitchenRepository kitchenRepo;
  late AttendanceRepository attendanceRepo;
  late GuestRepository guestRepo;
  late String adminId;
  late String dishCatId;
  late String riceItemId;
  late String oilItemId;
  late String kgUnitId;
  late String lunchMealId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    authRepo = AuthRepository(db);
    kitchenRepo = KitchenRepository(db);
    attendanceRepo = AttendanceRepository(db);
    guestRepo = GuestRepository(db);

    await DatabaseSeeder.seedInitialData(db);
    await authRepo.createInitialSuperAdmin(
      loginId: 'root.admin',
      fullName: 'Root Admin',
      password: 'StrongPass1!',
    );
    final login = await authRepo.authenticate(
      loginId: 'root.admin',
      password: 'StrongPass1!',
    );
    adminId = login.userId!;

    final dishCats = await kitchenRepo.listDishCategories();
    dishCatId = dishCats.first.id;

    final units = await kitchenRepo.listUnits();
    kgUnitId = units.firstWhere((u) => u.code == 'KG').id;

    final invCats = await db.select(db.inventoryCategories).get();
    final riceCat = invCats.firstWhere((c) => c.code == 'RICE_GRAINS').id;
    final oilCat = invCats.firstWhere((c) => c.code == 'OILS_GHEE').id;
    final locs = await db.select(db.storageLocations).get();
    final mainLoc = locs.firstWhere((l) => l.code == 'MAIN_GROCERY').id;

    final now = DateTime.now().toUtc();
    riceItemId = 'item-rice-01';
    oilItemId = 'item-oil-01';
    await db.into(db.inventoryItems).insert(
          InventoryItemsCompanion.insert(
            id: riceItemId,
            itemCode: 'ITEM00001',
            name: 'Basmati Rice',
            categoryId: riceCat,
            baseUnitId: kgUnitId,
            defaultLocationId: mainLoc,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.inventoryItems).insert(
          InventoryItemsCompanion.insert(
            id: oilItemId,
            itemCode: 'ITEM00002',
            name: 'Sunflower Oil',
            categoryId: oilCat,
            baseUnitId: kgUnitId,
            defaultLocationId: mainLoc,
            createdAt: now,
            updatedAt: now,
          ),
        );

    final meals = await guestRepo.listMealTypes();
    lunchMealId = meals.firstWhere((m) => m.code == 'LUNCH').id;
  });

  tearDown(() async {
    await db.close();
  });

  test('manages dishes, recipe versions, weekly templates, and daily menus',
      () async {
    final dishId = await kitchenRepo.createDishWithRecipe(
      createdByUserId: adminId,
      name: 'Jeera Rice',
      categoryId: dishCatId,
      servingQtyScaled: 100000, // 10 servings
      prepTimeMinutes: 25,
      instructions: 'Cook basmati rice with cumin.',
      ingredients: [
        RecipeIngredientInput(
          inventoryItemId: riceItemId,
          unitId: kgUnitId,
          quantityScaled: 10000, // 1.0000 kg per 10 servings
        ),
      ],
    );

    var dishes = await kitchenRepo.listDishes();
    expect(dishes.single.code, 'DISH0001');
    expect(dishes.single.currentRecipeVersion, 1);
    final v1RecipeId = dishes.single.currentRecipeId;

    // Create v2 recipe; v1 remains preserved
    final v2RecipeId = await kitchenRepo.createNewRecipeVersion(
      createdByUserId: adminId,
      dishId: dishId,
      servingQtyScaled: 100000,
      prepTimeMinutes: 30,
      instructions: 'Soak 20 mins then cook.',
      ingredients: [
        RecipeIngredientInput(
          inventoryItemId: riceItemId,
          unitId: kgUnitId,
          quantityScaled: 12000, // 1.2000 kg per 10 servings
        ),
      ],
    );

    dishes = await kitchenRepo.listDishes();
    expect(dishes.single.currentRecipeVersion, 2);
    expect(dishes.single.currentRecipeId, v2RecipeId);

    // Weekly template pins v1 specifically; applying to Monday 2026-11-30 preserves v1
    final tmplId = await kitchenRepo.createWeeklyTemplate(
      createdByUserId: adminId,
      name: 'Standard Week',
    );
    await kitchenRepo.addWeeklyTemplateItem(
      templateId: tmplId,
      dayOfWeek: DateTime.monday,
      mealTypeId: lunchMealId,
      dishId: dishId,
      recipeId: v1RecipeId,
    );

    await kitchenRepo.applyWeeklyTemplateToDate(
      templateId: tmplId,
      menuDate: '2026-11-30',
      actorUserId: adminId,
    );

    final dailyItems = await kitchenRepo.getDailyMenuItems(
      menuDate: '2026-11-30',
      mealTypeId: lunchMealId,
    );
    expect(dailyItems.length, 1);
    expect(dailyItems.single.recipeId, v1RecipeId);
    expect(dailyItems.single.recipeVersion, 1);
  });

  test('estimates, adjusts with substitution, confirms consumption, and creates requisition',
      () async {
    final dishId = await kitchenRepo.createDishWithRecipe(
      createdByUserId: adminId,
      name: 'Dal Tadka',
      categoryId: dishCatId,
      servingQtyScaled: 100000, // 10 servings
      prepTimeMinutes: 35,
      instructions: 'Boil and temper.',
      ingredients: [
        RecipeIngredientInput(
          inventoryItemId: riceItemId,
          unitId: kgUnitId,
          quantityScaled: 20000, // 2 kg per 10 servings
        ),
      ],
    );
    final dishes = await kitchenRepo.listDishes();
    await kitchenRepo.setDailyMenuItem(
      menuDate: '2026-11-30',
      mealTypeId: lunchMealId,
      dishId: dishId,
      recipeId: dishes.single.currentRecipeId,
      actorUserId: adminId,
    );

    final sessions = await attendanceRepo.prepareSessionsForDate(
      sessionDate: '2026-11-30',
      actorUserId: adminId,
    );
    final lunchSessionId =
        sessions.firstWhere((s) => s.mealTypeCode == 'LUNCH').id;

    // 50 expected headcount -> 5x recipe -> 10.0000 kg (100000 scaled)
    final prepId = await kitchenRepo.generateEstimatedPreparation(
      mealSessionId: lunchSessionId,
      expectedHeadcount: 50,
      actorUserId: adminId,
    );

    var detail = await kitchenRepo.getPreparationDetail(prepId);
    expect(detail!.ingredients.single.estimatedQtyScaled, 100000);

    // Adjust + substitute ingredient
    final prepIngId = detail.ingredients.single.id;
    await kitchenRepo.adjustPreparationIngredient(
      prepIngredientId: prepIngId,
      adjustedQtyScaled: 110000,
      substituteInventoryItemId: oilItemId,
    );

    detail = await kitchenRepo.getPreparationDetail(prepId);
    expect(detail!.status, 'ADJUSTED');
    expect(detail.ingredients.single.inventoryItemId, oilItemId);
    expect(detail.ingredients.single.substitutedFromItemId, riceItemId);

    // Confirm consumption
    await kitchenRepo.confirmPreparationConsumption(
      preparationId: prepId,
      actualConsumedByIngredientId: {prepIngId: 105000},
      actorUserId: adminId,
    );
    detail = await kitchenRepo.getPreparationDetail(prepId);
    expect(detail!.status, 'CONFIRMED');
    expect(detail.ingredients.single.actualConsumedQtyScaled, 105000);

    await kitchenRepo.recordLeftover(
      preparationId: prepId,
      dishId: dishId,
      leftoverQtyScaled: 20000,
      disposition: 'Staff dinner',
      actorUserId: adminId,
    );
    await kitchenRepo.recordWastage(
      preparationId: prepId,
      dishId: dishId,
      wastageQtyScaled: 5000,
      reason: 'Spillage',
      actorUserId: adminId,
    );

    // Kitchen requisition + central approval request
    await kitchenRepo.createKitchenRequisition(
      requestedByUserId: adminId,
      itemQtyScaled: {riceItemId: 500000},
      reason: 'Weekly stock indent',
    );

    final reqs = await kitchenRepo.listKitchenRequisitions();
    expect(reqs.single.requisitionNo, 'REQ000001');
    expect(reqs.single.status, 'PENDING_APPROVAL');
    final approvals = await db.select(db.approvalRequests).get();
    expect(approvals.single.actionType, 'STOCK_REQUISITION');
  });
}
