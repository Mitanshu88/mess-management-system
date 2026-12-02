import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'members.dart';

class MemberQrCredentials extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get qrTokenHash => text().unique()();

  IntColumn get qrVersion => integer()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  TextColumn get issuedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get issuedAt => dateTime()();

  TextColumn get revokedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get revokedAt => dateTime().nullable()();

  TextColumn get revokedReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
