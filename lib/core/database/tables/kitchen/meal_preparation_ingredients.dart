import 'package:drift/drift.dart';

import '../inventory/inventory_items.dart';
import '../inventory/units.dart';
import 'meal_preparation_items.dart';
import 'recipe_ingredients.dart';

class MealPreparationIngredients extends Table {
  TextColumn get id => text()();

  TextColumn get preparationItemId =>
      text().references(MealPreparationItems, #id)();

  TextColumn get recipeIngredientId =>
      text().nullable().references(RecipeIngredients, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get substitutedFromItemId =>
      text().nullable().references(InventoryItems, #id)();

  TextColumn get unitId =>
      text().references(Units, #id)();

  IntColumn get estimatedQtyScaled => integer()();

  IntColumn get adjustedQtyScaled => integer()();

  IntColumn get actualConsumedQtyScaled =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
