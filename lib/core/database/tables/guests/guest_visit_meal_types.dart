import 'package:drift/drift.dart';

import '../attendance/meal_types.dart';
import 'guest_visits.dart';

class GuestVisitMealTypes extends Table {
  TextColumn get id => text()();

  TextColumn get guestVisitId =>
      text().references(GuestVisits, #id)();

  TextColumn get mealTypeId =>
      text().references(MealTypes, #id)();

  @override
  Set<Column> get primaryKey => {id};
}
