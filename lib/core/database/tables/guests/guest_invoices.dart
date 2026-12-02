import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'guest_visits.dart';

class GuestInvoices extends Table {
  TextColumn get id => text()();

  TextColumn get invoiceNo => text().unique()();

  TextColumn get guestVisitId =>
      text().references(GuestVisits, #id)();

  TextColumn get invoiceDate => text()();

  IntColumn get totalAmountPaise => integer()();

  IntColumn get paidAmountPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get refundedAmountPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get status =>
      text().withDefault(const Constant('DRAFT'))();

  TextColumn get createdBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
