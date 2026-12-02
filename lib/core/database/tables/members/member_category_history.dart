import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'member_categories.dart';
import 'members.dart';

class MemberCategoryHistory extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get categoryId =>
      text().references(MemberCategories, #id)();

  TextColumn get effectiveFromDate => text()();

  TextColumn get effectiveToDate => text().nullable()();

  TextColumn get reason => text()();

  TextColumn get changedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
