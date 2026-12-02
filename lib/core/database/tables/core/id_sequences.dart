import 'package:drift/drift.dart';

class IdSequences extends Table {
  TextColumn get prefix => text()();

  IntColumn get currentValue =>
      integer().withDefault(const Constant(0))();

  IntColumn get padLength => integer()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {prefix};
}
