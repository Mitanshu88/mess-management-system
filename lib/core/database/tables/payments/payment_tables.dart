import 'package:drift/drift.dart';

import '../guests/guest_invoices.dart';
import '../guests/guest_visits.dart';
import '../members/members.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';
import '../billing/billing_tables.dart';

class PaymentMethods extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()(); // CASH | ONLINE | BANK_TRANSFER | CHEQUE

  TextColumn get name => text().unique()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class Payments extends Table {
  TextColumn get id => text()();

  TextColumn get receiptNo => text().unique()();

  TextColumn get payerType => text()(); // MEMBER | GUEST | WALK_IN

  TextColumn get memberId =>
      text().nullable().references(Members, #id)();

  TextColumn get guestVisitId =>
      text().nullable().references(GuestVisits, #id)();

  IntColumn get totalAmountPaise => integer()();

  IntColumn get refundedAmountPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get paymentDate => text()();

  TextColumn get status =>
      text().withDefault(const Constant('POSTED'))(); // POSTED | REVERSED

  TextColumn get receivedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get receivedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PaymentLines extends Table {
  TextColumn get id => text()();

  TextColumn get paymentId => text().references(Payments, #id)();

  TextColumn get paymentMethodId =>
      text().references(PaymentMethods, #id)();

  IntColumn get amountPaise => integer()();

  TextColumn get referenceNo => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class PaymentAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get paymentId => text().references(Payments, #id)();

  TextColumn get targetType =>
      text()(); // MONTHLY_BILL | GUEST_INVOICE | BAR_SALE | MEMBER_ADVANCE

  TextColumn get targetId => text()();

  IntColumn get allocatedPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class PaymentReceipts extends Table {
  TextColumn get id => text()();

  TextColumn get paymentId =>
      text().unique().references(Payments, #id)();

  IntColumn get printCount =>
      integer().withDefault(const Constant(1))();

  DateTimeColumn get lastPrintedAt => dateTime().nullable()();

  DateTimeColumn get generatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class MemberAdvances extends Table {
  TextColumn get id => text()();

  TextColumn get memberId =>
      text().unique().references(Members, #id)();

  IntColumn get balancePaise =>
      integer().withDefault(const Constant(0))();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class AdvanceAdjustments extends Table {
  TextColumn get id => text()();

  TextColumn get memberId => text().references(Members, #id)();

  TextColumn get adjustmentType =>
      text()(); // OVERPAYMENT_CREDIT | AUTO_FIFO_BILL_APPLICATION | REVERSAL | REFUND

  TextColumn get paymentId =>
      text().nullable().references(Payments, #id)();

  TextColumn get monthlyBillId =>
      text().nullable().references(MonthlyBills, #id)();

  IntColumn get deltaPaise => integer()();

  IntColumn get balanceAfterPaise => integer()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PaymentReversals extends Table {
  TextColumn get id => text()();

  TextColumn get paymentId =>
      text().unique().references(Payments, #id)();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get reversedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reversedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PaymentRefunds extends Table {
  TextColumn get id => text()();

  TextColumn get refundNo => text().unique()();

  TextColumn get payerType => text()(); // MEMBER | GUEST | WALK_IN

  TextColumn get memberId =>
      text().nullable().references(Members, #id)();

  TextColumn get guestVisitId =>
      text().nullable().references(GuestVisits, #id)();

  TextColumn get guestInvoiceId =>
      text().nullable().references(GuestInvoices, #id)();

  TextColumn get sourcePaymentId =>
      text().nullable().references(Payments, #id)();

  TextColumn get paymentMethodId =>
      text().references(PaymentMethods, #id)();

  IntColumn get amountPaise => integer()();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get refundedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get refundedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
