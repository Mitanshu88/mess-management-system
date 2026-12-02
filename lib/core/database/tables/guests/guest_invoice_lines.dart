import 'package:drift/drift.dart';

import 'guest_invoices.dart';
import 'guest_meal_attendance.dart';

class GuestInvoiceLines extends Table {
  TextColumn get id => text()();

  TextColumn get guestInvoiceId =>
      text().references(GuestInvoices, #id)();

  TextColumn get guestAttendanceId =>
      text().references(GuestMealAttendance, #id)();

  TextColumn get description => text()();

  IntColumn get ratePaise => integer()();

  IntColumn get amountPaise => integer()();

  BoolColumn get isReversed =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
