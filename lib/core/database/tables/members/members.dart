import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'member_categories.dart';

class Members extends Table {
  TextColumn get id => text()();

  TextColumn get memberCode => text().unique()();

  TextColumn get fullName => text()();

  TextColumn get currentCategoryId =>
      text().references(MemberCategories, #id)();

  TextColumn get joiningDate => text()();

  TextColumn get rankDesignation => text().nullable()();

  TextColumn get email => text().nullable()();

  TextColumn get departmentUnit => text().nullable()();

  TextColumn get address => text().nullable()();

  TextColumn get photoPath => text().nullable()();

  TextColumn get status =>
      text().withDefault(const Constant('ACTIVE'))();

  TextColumn get deactivatedDate => text().nullable()();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
