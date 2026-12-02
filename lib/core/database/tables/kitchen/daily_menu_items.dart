import 'package:drift/drift.dart';

import 'daily_menus.dart';
import 'dishes.dart';
import 'recipes.dart';

class DailyMenuItems extends Table {
  TextColumn get id => text()();

  TextColumn get dailyMenuId =>
      text().references(DailyMenus, #id)();

  TextColumn get dishId =>
      text().references(Dishes, #id)();

  TextColumn get recipeId =>
      text().references(Recipes, #id)();

  @override
  Set<Column> get primaryKey => {id};
}
