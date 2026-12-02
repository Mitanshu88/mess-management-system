import 'package:drift/drift.dart';

import '../inventory/inventory_items.dart';
import '../inventory/units.dart';
import 'recipes.dart';

class RecipeIngredients extends Table {
  TextColumn get id => text()();

  TextColumn get recipeId =>
      text().references(Recipes, #id)();

  TextColumn get inventoryItemId =>
      text().references(InventoryItems, #id)();

  TextColumn get unitId =>
      text().references(Units, #id)();

  IntColumn get quantityScaled => integer()();

  BoolColumn get isOptional =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
