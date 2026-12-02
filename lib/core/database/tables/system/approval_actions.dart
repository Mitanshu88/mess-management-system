import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'approval_requests.dart';

class ApprovalActions extends Table {
  TextColumn get id => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get action => text()();

  TextColumn get actorUserId =>
      text().references(StaffUsers, #id)();

  TextColumn get reason => text().nullable()();

  DateTimeColumn get actedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
