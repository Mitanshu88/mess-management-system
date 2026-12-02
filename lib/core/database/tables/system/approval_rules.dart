import 'package:drift/drift.dart';

class ApprovalRules extends Table {
  TextColumn get id => text()();

  TextColumn get actionType => text().unique()();

  BoolColumn get requiresSuperAdmin =>
      boolean().withDefault(const Constant(true))();

  IntColumn get thresholdPaise => integer().nullable()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
