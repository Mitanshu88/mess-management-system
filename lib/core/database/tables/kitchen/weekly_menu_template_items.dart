import 'package:drift/drift.dart';

import '../attendance/meal_types.dart';
import 'dishes.dart';
import 'recipes.dart';
import 'weekly_menu_templates.dart';

class WeeklyMenuTemplateItems extends Table {
  TextColumn get id => text()();

  TextColumn get templateId =>
      text().references(WeeklyMenuTemplates, #id)();

  IntColumn get dayOfWeek => integer()();

  TextColumn get mealTypeId =>
      text().references(MealTypes, #id)();

  TextColumn get dishId =>
      text().references(Dishes, #id)();

  TextColumn get recipeId =>
      text().references(Recipes, #id)();

  @override
  Set<Column> get primaryKey => {id};
}
