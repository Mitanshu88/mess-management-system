import 'package:drift/drift.dart';

import '../staff_users.dart';

class ApprovalRequests extends Table {
  TextColumn get id => text()();

  TextColumn get actionType => text()();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text()();

  TextColumn get requestedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get requestedAt => dateTime()();

  TextColumn get requestReason => text()();

  TextColumn get status =>
      text().withDefault(const Constant('PENDING'))();

  TextColumn get decidedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get decidedAt => dateTime().nullable()();

  TextColumn get decisionReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
