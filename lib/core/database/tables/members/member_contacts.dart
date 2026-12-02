import 'package:drift/drift.dart';

import 'members.dart';

class MemberContacts extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get contactType =>
      text().withDefault(const Constant('MOBILE'))();

  TextColumn get phoneNumber => text()();

  BoolColumn get isPrimary =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
