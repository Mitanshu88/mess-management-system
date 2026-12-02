import 'package:drift/drift.dart';

import '../staff_users.dart';

class AuditLogs extends Table {
  TextColumn get id => text()();

  TextColumn get eventType => text()();

  TextColumn get entityType => text()();

  TextColumn get entityId => text()();

  TextColumn get actorUserId =>
      text().nullable().references(StaffUsers, #id)();

  TextColumn get actorRoleCode => text().nullable()();

  TextColumn get summary => text()();

  TextColumn get beforeJson => text().nullable()();

  TextColumn get afterJson => text().nullable()();

  TextColumn get reason => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
