import 'package:drift/drift.dart';

import 'units.dart';

class UnitConversions extends Table {
  TextColumn get id => text()();

  TextColumn get fromUnitId => text().references(Units, #id)();

  TextColumn get toUnitId => text().references(Units, #id)();

  IntColumn get multiplierScaled => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
