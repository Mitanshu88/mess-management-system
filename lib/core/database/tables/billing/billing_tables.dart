import 'package:drift/drift.dart';

import '../attendance/meal_types.dart';
import '../members/member_categories.dart';
import '../members/members.dart';
import '../staff_users.dart';
import '../system/approval_requests.dart';

class BillingPolicies extends Table {
  TextColumn get id => text()();

  TextColumn get proRataBasis =>
      text().withDefault(const Constant('ACTUAL_CALENDAR_DAYS'))();

  BoolColumn get proRataEnabled =>
      boolean().withDefault(const Constant(true))();

  IntColumn get dueDayOfMonth =>
      integer().withDefault(const Constant(10))();

  IntColumn get latePenaltyPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get effectiveFromDate => text().unique()();

  TextColumn get updatedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BillingPeriods extends Table {
  TextColumn get id => text()();

  TextColumn get periodMonth => text().unique()(); // YYYY-MM

  TextColumn get status =>
      text().withDefault(const Constant('OPEN'))(); // OPEN | CLOSED

  TextColumn get closedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get closedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class BillingRatePlans extends Table {
  TextColumn get id => text()();

  TextColumn get code => text().unique()();

  TextColumn get name => text()();

  TextColumn get effectiveFromDate => text()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class MemberCategoryRates extends Table {
  TextColumn get id => text()();

  TextColumn get ratePlanId =>
      text().references(BillingRatePlans, #id)();

  TextColumn get memberCategoryId =>
      text().references(MemberCategories, #id)();

  IntColumn get fixedMonthlyChargePaise => integer()();

  TextColumn get effectiveFromDate => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class MemberRateAssignments extends Table {
  TextColumn get id => text()();

  TextColumn get memberId => text().references(Members, #id)();

  TextColumn get ratePlanId =>
      text().references(BillingRatePlans, #id)();

  TextColumn get effectiveFromDate => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class MemberBillingPolicies extends Table {
  TextColumn get id => text()();

  TextColumn get memberCategoryId =>
      text().unique().references(MemberCategories, #id)();

  TextColumn get zeroAttendancePolicy =>
      text().withDefault(const Constant('CHARGE_FIXED_ONLY'))();

  IntColumn get minimumChargePaise =>
      integer().withDefault(const Constant(0))();

  BoolColumn get allowProRata =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class BillingCalculationRuns extends Table {
  TextColumn get id => text()();

  TextColumn get billingPeriodId =>
      text().references(BillingPeriods, #id)();

  IntColumn get billsGeneratedCount => integer()();

  TextColumn get runBy => text().references(StaffUsers, #id)();

  DateTimeColumn get runAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class MonthlyBills extends Table {
  TextColumn get id => text()();

  TextColumn get billNo => text().unique()();

  TextColumn get billingPeriodId =>
      text().references(BillingPeriods, #id)();

  TextColumn get memberId => text().references(Members, #id)();

  TextColumn get categoryIdSnapshot =>
      text().references(MemberCategories, #id)();

  IntColumn get previousOutstandingPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get totalChargesPaise => integer()();

  IntColumn get totalCreditsPaise =>
      integer().withDefault(const Constant(0))();

  IntColumn get netPayablePaise => integer()();

  IntColumn get paidAmountPaise =>
      integer().withDefault(const Constant(0))();

  TextColumn get dueDate => text()();

  TextColumn get status =>
      text().withDefault(const Constant('DRAFT'))();

  TextColumn get approvedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get approvedAt => dateTime().nullable()();

  TextColumn get finalisedBy =>
      text().nullable().references(StaffUsers, #id)();

  DateTimeColumn get finalisedAt => dateTime().nullable()();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class MonthlyBillLines extends Table {
  TextColumn get id => text()();

  TextColumn get monthlyBillId =>
      text().references(MonthlyBills, #id)();

  TextColumn get lineType => text()();

  TextColumn get description => text()();

  IntColumn get quantityScaled => integer()();

  IntColumn get unitRatePaise => integer()();

  IntColumn get amountPaise => integer()();

  TextColumn get sourceType => text().nullable()();

  TextColumn get sourceId => text().nullable()();

  BoolColumn get isReversed =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class MonthlyBillRateSnapshots extends Table {
  TextColumn get id => text()();

  TextColumn get monthlyBillId =>
      text().references(MonthlyBills, #id)();

  TextColumn get mealTypeId =>
      text().nullable().references(MealTypes, #id)();

  IntColumn get ratePaise => integer()();

  TextColumn get effectiveFromDate => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class BillAdjustments extends Table {
  TextColumn get id => text()();

  TextColumn get monthlyBillId =>
      text().references(MonthlyBills, #id)();

  TextColumn get adjustmentType => text()(); // CREDIT | DEBIT | PENALTY

  IntColumn get amountPaise => integer()();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().nullable().references(ApprovalRequests, #id)();

  TextColumn get createdBy => text().references(StaffUsers, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BillReversals extends Table {
  TextColumn get id => text()();

  TextColumn get monthlyBillId =>
      text().unique().references(MonthlyBills, #id)();

  TextColumn get reason => text()();

  TextColumn get approvalRequestId =>
      text().references(ApprovalRequests, #id)();

  TextColumn get reversedBy => text().references(StaffUsers, #id)();

  DateTimeColumn get reversedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
