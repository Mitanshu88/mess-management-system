import 'package:drift/drift.dart';

import '../members/members.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'permanent_guests.dart';

class GuestVisits extends Table {
  TextColumn get id => text()();

  TextColumn get guestType => text()();

  TextColumn get permanentGuestId =>
      text().nullable().references(PermanentGuests, #id)();

  TextColumn get guestName => text()();

  TextColumn get mobileNumber => text().nullable()();

  TextColumn get sponsorMemberId =>
      text().references(Members, #id)();

  TextColumn get visitStartDate => text()();

  TextColumn get visitEndDate => text()();

  TextColumn get billingMode => text()();

  TextColumn get status =>
      text().withDefault(const Constant('ACTIVE'))();

  TextColumn get cancelReason => text().nullable()();

  TextColumn get cancelledBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get cancelledAt => dateTime().nullable()();

  TextColumn get limitOverrideReason => text().nullable()();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
