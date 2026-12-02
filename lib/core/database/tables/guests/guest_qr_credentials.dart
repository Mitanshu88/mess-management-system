import 'package:drift/drift.dart';

import '../staff_users.dart';
import 'guest_visits.dart';

class GuestQrCredentials extends Table {
  TextColumn get id => text()();

  TextColumn get guestVisitId =>
      text().unique().references(GuestVisits, #id)();

  TextColumn get qrTokenHash => text().unique()();

  TextColumn get qrPayloadEncrypted => text()();

  TextColumn get expiresAfterDate => text()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  TextColumn get issuedBy =>
      text().references(StaffUsers, #id)();

  DateTimeColumn get issuedAt => dateTime()();

  DateTimeColumn get revokedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
