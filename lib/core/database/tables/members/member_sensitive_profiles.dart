import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'members.dart';

class MemberSensitiveProfiles extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().unique().references(Members, #id)();

  TextColumn get officialIdEncrypted => text()();

  TextColumn get officialIdHmacHash => text().unique()();

  IntColumn get keyVersion =>
      integer().withDefault(const Constant(1))();

  TextColumn get updatedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
