import 'package:drift/drift.dart';

import 'dishes.dart';
import 'meal_preparations.dart';
import 'recipes.dart';

class MealPreparationItems extends Table {
  TextColumn get id => text()();

  TextColumn get preparationId =>
      text().references(MealPreparations, #id)();

  TextColumn get dishId =>
      text().references(Dishes, #id)();

  TextColumn get recipeId =>
      text().references(Recipes, #id)();

  IntColumn get plannedServingsScaled => integer()();

  IntColumn get actualServingsScaled =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
