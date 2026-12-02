import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'members.dart';

class MemberDocuments extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().references(Members, #id)();

  TextColumn get documentType => text()();

  TextColumn get documentTitle => text()();

  TextColumn get filePath => text()();

  TextColumn get fileSha256 => text()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  TextColumn get uploadedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get uploadedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
