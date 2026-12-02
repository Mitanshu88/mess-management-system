import 'package:drift/drift.dart';

import '../members/members.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';
import 'bar_masters.dart';

class BarSales extends Table {
  TextColumn get id => text()();

  TextColumn get transactionNo => text().unique()();

  TextColumn get saleType => text()(); // STANDARD | COMPLIMENTARY

  TextColumn get memberId =>
      text().nullable().references(Members, #id)();

  TextColumn get customerName => text().nullable()();

  IntColumn get subtotalPaise => integer()();

  IntColumn get discountPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get totalPaise => integer()();

  IntColumn get directPaymentTargetPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get memberAccountPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get eligibilityApprovalId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get status =>
      text().withDefault(const Constant('COMPLETED'))();

  TextColumn get saleDate => text()();

  TextColumn get soldBy => text().references(StaffUsers, #id)();

  DateTimeColumn get soldAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarSaleItems extends Table {
  TextColumn get id => text()();

  TextColumn get barSaleId => text().references(BarSales, #id)();

  TextColumn get barItemId => text().references(BarItems, #id)();

  IntColumn get quantityScaled => integer()();

  IntColumn get reversedQtyScaled =>
      integer().withDefault(const Constant(0))();

  IntColumn get catalogPricePaise => integer()();

  IntColumn get appliedPricePaise => integer()();

  TextColumn get priceOverrideApprovalId =>
      text().nullable().references(ApprovalRequests, #id)();

  IntColumn get lineTotalPaise => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarPayments extends Table {
  TextColumn get id => text()();

  TextColumn get barSaleId => text().references(BarSales, #id)();

  IntColumn get totalPaidPaise => integer()();

  TextColumn get paymentDate => text()();

  TextColumn get status =>
      text().withDefault(const Constant('POSTED'))();

  TextColumn get receivedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get receivedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarPaymentAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get barPaymentId => text().references(BarPayments, #id)();

  TextColumn get paymentMethodCode => text()(); // CASH | ONLINE

  IntColumn get amountPaise => integer()();

  TextColumn get referenceNo => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarTransactionDiscounts extends Table {
  TextColumn get id => text()();

  TextColumn get barSaleId => text().references(BarSales, #id)();

  IntColumn get discountPaise => integer()();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get appliedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get appliedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BarComplimentaryRecords extends Table {
  TextColumn get id => text()();

  TextColumn get barSaleId =>
      text().unique().references(BarSales, #id)();

  TextColumn get recipientName => text()();

  IntColumn get estimatedValuePaise => integer()();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get authorizedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get authorizedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
