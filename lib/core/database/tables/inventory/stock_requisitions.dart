import 'package:drift/drift.dart';

import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'storage_locations.dart';

class StockRequisitions extends Table {
  TextColumn get id => text()();

  TextColumn get requisitionNo => text().unique()();

  TextColumn get requestingDepartment => text()();

  TextColumn get fromLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get toLocationId =>
      text().references(StorageLocations, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('PENDING_APPROVAL'))();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get requestedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get requestedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
