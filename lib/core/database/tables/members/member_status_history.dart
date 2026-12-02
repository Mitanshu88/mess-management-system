import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'members.dart';

class MemberStatusHistory extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get previousStatus => text().nullable()();

  TextColumn get newStatus => text()();

  TextColumn get effectiveDate => text()();

  TextColumn get reason => text()();

  TextColumn get changedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
