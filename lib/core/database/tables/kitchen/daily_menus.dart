import 'package:drift/drift.dart';

import '../attendance/meal_types.dart';
import '../staff_users.dart';
import 'weekly_menu_templates.dart';

class DailyMenus extends Table {
  TextColumn get id => text()();

  TextColumn get menuDate => text()();

  TextColumn get mealTypeId =>
      text().references(MealTypes, #id)();

  TextColumn get sourceTemplateId =>
      text().nullable().references(WeeklyMenuTemplates, #id)();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
