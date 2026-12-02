import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/attendance/attendance_corrections.dart';
import 'tables/attendance/meal_rates.dart';
import 'tables/attendance/meal_sessions.dart';
import 'tables/attendance/meal_types.dart';
import 'tables/attendance/member_meal_attendance.dart';
import 'tables/bar/bar_masters.dart';
import 'tables/bar/bar_reversals.dart';
import 'tables/bar/bar_sales.dart';
import 'tables/billing/billing_tables.dart';
import 'tables/core/id_sequences.dart';
import 'tables/finance/finance_tables.dart';
import 'tables/finance/treasury_expense_tables.dart';
import 'tables/payments/payment_tables.dart';
import 'tables/core/password_history.dart';
import 'tables/departments.dart';
import 'tables/guests/guest_attendance_corrections.dart';
import 'tables/guests/guest_invoice_lines.dart';
import 'tables/guests/guest_invoices.dart';
import 'tables/guests/guest_meal_attendance.dart';
import 'tables/guests/guest_policies.dart';
import 'tables/guests/guest_qr_credentials.dart';
import 'tables/guests/guest_visit_meal_types.dart';
import 'tables/guests/guest_visits.dart';
import 'tables/guests/permanent_guests.dart';
import 'tables/inventory/goods_receipts.dart';
import 'tables/inventory/inventory_categories.dart';
import 'tables/inventory/inventory_items.dart';
import 'tables/inventory/inventory_movements.dart';
import 'tables/inventory/purchase_orders.dart';
import 'tables/inventory/stock_ledger.dart';
import 'tables/inventory/stock_requisition_items.dart';
import 'tables/inventory/stock_requisitions.dart';
import 'tables/inventory/storage_locations.dart';
import 'tables/inventory/supplier_finance.dart';
import 'tables/inventory/suppliers.dart';
import 'tables/inventory/unit_conversions.dart';
import 'tables/inventory/units.dart';
import 'tables/kitchen/daily_menu_items.dart';
import 'tables/kitchen/daily_menus.dart';
import 'tables/kitchen/dish_categories.dart';
import 'tables/kitchen/dishes.dart';
import 'tables/kitchen/meal_leftovers.dart';
import 'tables/kitchen/meal_preparation_ingredients.dart';
import 'tables/kitchen/meal_preparation_items.dart';
import 'tables/kitchen/meal_preparations.dart';
import 'tables/kitchen/meal_wastage.dart';
import 'tables/kitchen/recipe_ingredients.dart';
import 'tables/kitchen/recipes.dart';
import 'tables/kitchen/weekly_menu_template_items.dart';
import 'tables/kitchen/weekly_menu_templates.dart';
import 'tables/login_attempts.dart';
import 'tables/members/member_categories.dart';
import 'tables/members/member_category_history.dart';
import 'tables/members/member_contacts.dart';
import 'tables/members/member_documents.dart';
import 'tables/members/member_qr_credentials.dart';
import 'tables/members/member_sensitive_profiles.dart';
import 'tables/members/member_status_history.dart';
import 'tables/members/members.dart';
import 'tables/staff_users.dart';
import 'tables/system/approval_actions.dart';
import 'tables/system/approval_requests.dart';
import 'tables/system/approval_rules.dart';
import 'tables/system/audit_logs.dart';
import 'tables/system/backup_tables.dart';
import 'tables/system/group12_tables.dart';
import 'tables/system/system_setting_versions.dart';
import 'tables/system/system_settings.dart';
import 'tables/user_roles.dart';
import 'tables/user_security_settings.dart';
import 'tables/user_sessions.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Departments,
    UserRoles,
    StaffUsers,
    UserSessions,
    LoginAttempts,
    UserSecuritySettings,
    IdSequences,
    PasswordHistory,
    AuditLogs,
    SystemSettings,
    SystemSettingVersions,
    ApprovalRules,
    ApprovalRequests,
    ApprovalActions,
    MemberCategories,
    Members,
    MemberContacts,
    MemberSensitiveProfiles,
    MemberDocuments,
    MemberCategoryHistory,
    MemberStatusHistory,
    MemberQrCredentials,
    MealTypes,
    MealRates,
    MealSessions,
    MemberMealAttendance,
    AttendanceCorrections,
    GuestPolicies,
    PermanentGuests,
    GuestVisits,
    GuestVisitMealTypes,
    GuestQrCredentials,
    GuestMealAttendance,
    GuestAttendanceCorrections,
    GuestInvoices,
    GuestInvoiceLines,
    InventoryCategories,
    Units,
    UnitConversions,
    StorageLocations,
    InventoryItems,
    Suppliers,
    SupplierItems,
    SupplierPriceHistory,
    PurchaseOrders,
    PurchaseOrderItems,
    PurchaseOrderRevisions,
    GoodsReceipts,
    GoodsReceiptItems,
    QualityInspections,
    QualityInspectionItems,
    InventoryBatches,
    StockLedger,
    StockFifoAllocations,
    SupplierInvoices,
    SupplierInvoiceLines,
    SupplierPayments,
    SupplierPaymentAllocations,
    StockRequisitions,
    StockRequisitionItems,
    StockIssues,
    StockIssueItems,
    StockTransfers,
    StockTransferItems,
    StockTransferBatchAllocations,
    StockTransferReceipts,
    StockTransferReceiptItems,
    StockReturns,
    StockReturnItems,
    SupplierReturns,
    SupplierReturnItems,
    StockAdjustments,
    StockAdjustmentItems,
    PhysicalStockCounts,
    PhysicalStockCountItems,
    InventoryWastage,
    InventoryWastageItems,
    InventoryAlerts,
    DishCategories,
    Dishes,
    Recipes,
    RecipeIngredients,
    WeeklyMenuTemplates,
    WeeklyMenuTemplateItems,
    DailyMenus,
    DailyMenuItems,
    MealPreparations,
    MealPreparationItems,
    MealPreparationIngredients,
    MealLeftovers,
    MealWastage,
    BarCategories,
    BarItems,
    BarItemPrices,
    BarEligibilityRules,
    BarComplimentaryLimits,
    BarSales,
    BarSaleItems,
    BarPayments,
    BarPaymentAllocations,
    BarTransactionDiscounts,
    BarComplimentaryRecords,
    BarSaleBatchAllocations,
    BarTransactionReversals,
    BarCashReconciliations,
    BillingPolicies,
    BillingPeriods,
    BillingRatePlans,
    MemberCategoryRates,
    MemberRateAssignments,
    MemberBillingPolicies,
    BillingCalculationRuns,
    MonthlyBills,
    MonthlyBillLines,
    MonthlyBillRateSnapshots,
    BillAdjustments,
    BillReversals,
    PaymentMethods,
    Payments,
    PaymentLines,
    PaymentAllocations,
    PaymentReceipts,
    MemberAdvances,
    AdvanceAdjustments,
    PaymentReversals,
    PaymentRefunds,
    FinancialYears,
    FinancialPeriods,
    AccountGroups,
    ChartOfAccounts,
    JournalEntries,
    JournalEntryLines,
    AccountingMappings,
    AccountPeriodClosures,
    AccountPeriodReopenings,
    TaxConfigurations,
    TaxTransactions,
    CashBankAccounts,
    CashBankTransactions,
    ExpenseCategories,
    Expenses,
    ExpenseApprovals,
    ExpensePayments,
    BankReconciliations,
    BankReconciliationItems,
    CashReconciliations,
    Notifications,
    NotificationReads,
    Attachments,
    ApplicationLogs,
    ReportExports,
    DashboardCache,
    DataArchives,
    SecurityKeyMetadata,
    SchemaMigrations,
    BackupHistory,
    RestoreHistory,
    ScheduledBackupConfigs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await migrator.createAll();
          await _createV4Indexes();
          await _createV5Indexes();
          await _createV6Indexes();
          await _createV7Indexes();
          await _createV8Indexes();
          await _createV9Indexes();
          await _createV10Indexes();
          await _createV11Indexes();
          await _createV12Indexes();
          await _createV13Indexes();
          await _createV14Indexes();
          await _createV15Indexes();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
        onUpgrade: (migrator, from, to) async {
          // Version 1 -> Version 2
          if (from < 2) {
            await customStatement('''
              CREATE TABLE staff_users_new (
                id TEXT NOT NULL PRIMARY KEY,
                employee_code TEXT NOT NULL UNIQUE,
                password_hash TEXT NOT NULL,
                full_name TEXT NOT NULL,
                role_id TEXT NOT NULL REFERENCES user_roles(id),
                department_id TEXT REFERENCES departments(id),
                must_change_password INTEGER NOT NULL DEFAULT 1,
                failed_login_attempts INTEGER NOT NULL DEFAULT 0,
                account_status TEXT NOT NULL DEFAULT 'ACTIVE',
                preferred_language TEXT NOT NULL DEFAULT 'en',
                last_login_at INTEGER,
                password_changed_at INTEGER,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');

            await customStatement('''
              INSERT INTO staff_users_new (
                id, employee_code, password_hash, full_name,
                role_id, department_id, must_change_password,
                failed_login_attempts, account_status,
                preferred_language, last_login_at,
                password_changed_at, created_at, updated_at
              )
              SELECT
                id, employee_code, password_hash, full_name,
                role_id, department_id, 1, 0,
                CASE WHEN is_active = 1
                  THEN 'ACTIVE' ELSE 'INACTIVE' END,
                preferred_language, last_login_at, NULL,
                created_at, updated_at
              FROM staff_users
            ''');

            await customStatement('DROP TABLE staff_users');

            await customStatement(
              'ALTER TABLE staff_users_new RENAME TO staff_users',
            );
          }

          // Version 2 -> Version 3
          if (from < 3) {
            final obsoleteAccounts = await customSelect('''
              SELECT COUNT(*) AS total
              FROM staff_users
              WHERE role_id NOT IN (
                SELECT id
                FROM user_roles
                WHERE role_code IN ('SUPER_ADMIN', 'ADMIN')
              )
            ''').getSingle();

            final accountCount = obsoleteAccounts.read<int>('total');

            if (accountCount > 0) {
              throw StateError(
                'Migration stopped: $accountCount account(s) use '
                'obsolete roles. Review these accounts before migration.',
              );
            }

            await customStatement('''
              CREATE TABLE staff_users_new (
                id TEXT NOT NULL PRIMARY KEY,
                employee_code TEXT NOT NULL UNIQUE,
                password_hash TEXT NOT NULL,
                full_name TEXT NOT NULL,
                role_id TEXT NOT NULL REFERENCES user_roles(id),
                must_change_password INTEGER NOT NULL DEFAULT 1,
                failed_login_attempts INTEGER NOT NULL DEFAULT 0,
                account_status TEXT NOT NULL DEFAULT 'ACTIVE',
                preferred_language TEXT NOT NULL DEFAULT 'en',
                last_login_at INTEGER,
                password_changed_at INTEGER,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');

            await customStatement('''
              INSERT INTO staff_users_new (
                id, employee_code, password_hash, full_name,
                role_id, must_change_password, failed_login_attempts,
                account_status, preferred_language, last_login_at,
                password_changed_at, created_at, updated_at
              )
              SELECT
                id, employee_code, password_hash, full_name,
                role_id, must_change_password, failed_login_attempts,
                account_status, preferred_language, last_login_at,
                password_changed_at, created_at, updated_at
              FROM staff_users
            ''');

            await customStatement('DROP TABLE staff_users');

            await customStatement(
              'ALTER TABLE staff_users_new RENAME TO staff_users',
            );

            await customStatement('''
              DELETE FROM user_roles
              WHERE role_code NOT IN ('SUPER_ADMIN', 'ADMIN')
            ''');

            await customStatement('DROP TABLE IF EXISTS sync_queue');
          }

          // Version 3 -> Version 4
          if (from < 4) {
            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN login_id TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN login_id_normalized TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN mobile_number TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN email TEXT',
            );

            await customStatement(
              'ALTER TABLE staff_users ADD COLUMN created_by TEXT',
            );

            await migrator.createTable(userSessions);
            await migrator.createTable(loginAttempts);
            await migrator.createTable(userSecuritySettings);

            await _createV4Indexes();
          }

          // Version 4 -> Version 5
          if (from < 5) {
            await migrator.createTable(idSequences);
            await migrator.createTable(passwordHistory);
            await migrator.createTable(auditLogs);
            await migrator.createTable(systemSettings);
            await migrator.createTable(systemSettingVersions);

            await _createV5Indexes();
          }

          // Version 5 -> Version 6
          if (from < 6) {
            await migrator.createTable(memberCategories);
            await migrator.createTable(members);
            await migrator.createTable(memberContacts);
            await migrator.createTable(memberSensitiveProfiles);
            await migrator.createTable(memberDocuments);
            await migrator.createTable(memberCategoryHistory);
            await migrator.createTable(memberStatusHistory);
            await migrator.createTable(memberQrCredentials);

            await _createV6Indexes();
          }

          // Version 6 -> Version 7
          if (from < 7) {
            await migrator.createTable(approvalRequests);
            await migrator.createTable(mealTypes);
            await migrator.createTable(mealRates);
            await migrator.createTable(mealSessions);
            await migrator.createTable(guestPolicies);
            await migrator.createTable(permanentGuests);
            await migrator.createTable(guestVisits);
            await migrator.createTable(guestVisitMealTypes);
            await migrator.createTable(guestQrCredentials);
            await migrator.createTable(guestMealAttendance);
            await migrator.createTable(guestAttendanceCorrections);
            await migrator.createTable(guestInvoices);
            await migrator.createTable(guestInvoiceLines);

            await _createV7Indexes();
          }

          // Version 7 -> Version 8
          if (from < 8) {
            await migrator.createTable(approvalRules);
            await migrator.createTable(approvalActions);
            await migrator.createTable(memberMealAttendance);
            await migrator.createTable(attendanceCorrections);

            await _createV8Indexes();
          }

          // Version 8 -> Version 9
          if (from < 9) {
            await migrator.createTable(inventoryCategories);
            await migrator.createTable(units);
            await migrator.createTable(storageLocations);
            await migrator.createTable(inventoryItems);
            await migrator.createTable(stockRequisitions);
            await migrator.createTable(stockRequisitionItems);
            await migrator.createTable(dishCategories);
            await migrator.createTable(dishes);
            await migrator.createTable(recipes);
            await migrator.createTable(recipeIngredients);
            await migrator.createTable(weeklyMenuTemplates);
            await migrator.createTable(weeklyMenuTemplateItems);
            await migrator.createTable(dailyMenus);
            await migrator.createTable(dailyMenuItems);
            await migrator.createTable(mealPreparations);
            await migrator.createTable(mealPreparationItems);
            await migrator.createTable(mealPreparationIngredients);
            await migrator.createTable(mealLeftovers);
            await migrator.createTable(mealWastage);

            await _createV9Indexes();
          }

          // Version 9 -> Version 10
          if (from < 10) {
            await migrator.createTable(unitConversions);
            await migrator.createTable(suppliers);
            await migrator.createTable(supplierItems);
            await migrator.createTable(supplierPriceHistory);
            await migrator.createTable(purchaseOrders);
            await migrator.createTable(purchaseOrderItems);
            await migrator.createTable(purchaseOrderRevisions);
            await migrator.createTable(goodsReceipts);
            await migrator.createTable(goodsReceiptItems);
            await migrator.createTable(qualityInspections);
            await migrator.createTable(qualityInspectionItems);
            await migrator.createTable(inventoryBatches);
            await migrator.createTable(stockLedger);
            await migrator.createTable(stockFifoAllocations);
            await migrator.createTable(supplierInvoices);
            await migrator.createTable(supplierInvoiceLines);
            await migrator.createTable(supplierPayments);
            await migrator.createTable(supplierPaymentAllocations);
            await migrator.createTable(stockIssues);
            await migrator.createTable(stockIssueItems);
            await migrator.createTable(stockTransfers);
            await migrator.createTable(stockTransferItems);
            await migrator.createTable(stockTransferBatchAllocations);
            await migrator.createTable(stockTransferReceipts);
            await migrator.createTable(stockTransferReceiptItems);
            await migrator.createTable(stockReturns);
            await migrator.createTable(stockReturnItems);
            await migrator.createTable(supplierReturns);
            await migrator.createTable(supplierReturnItems);
            await migrator.createTable(stockAdjustments);
            await migrator.createTable(stockAdjustmentItems);
            await migrator.createTable(physicalStockCounts);
            await migrator.createTable(physicalStockCountItems);
            await migrator.createTable(inventoryWastage);
            await migrator.createTable(inventoryWastageItems);
            await migrator.createTable(inventoryAlerts);

            await _createV10Indexes();
          }

          // Version 10 -> Version 11
          if (from < 11) {
            await migrator.createTable(barCategories);
            await migrator.createTable(barItems);
            await migrator.createTable(barItemPrices);
            await migrator.createTable(barEligibilityRules);
            await migrator.createTable(barComplimentaryLimits);
            await migrator.createTable(barSales);
            await migrator.createTable(barSaleItems);
            await migrator.createTable(barPayments);
            await migrator.createTable(barPaymentAllocations);
            await migrator.createTable(barTransactionDiscounts);
            await migrator.createTable(barComplimentaryRecords);
            await migrator.createTable(barSaleBatchAllocations);
            await migrator.createTable(barTransactionReversals);
            await migrator.createTable(barCashReconciliations);

            await _createV11Indexes();
          }

          // Version 11 -> Version 12
          if (from < 12) {
            await migrator.createTable(billingPolicies);
            await migrator.createTable(billingPeriods);
            await migrator.createTable(billingRatePlans);
            await migrator.createTable(memberCategoryRates);
            await migrator.createTable(memberRateAssignments);
            await migrator.createTable(memberBillingPolicies);
            await migrator.createTable(billingCalculationRuns);
            await migrator.createTable(monthlyBills);
            await migrator.createTable(monthlyBillLines);
            await migrator.createTable(monthlyBillRateSnapshots);
            await migrator.createTable(billAdjustments);
            await migrator.createTable(billReversals);
            await migrator.createTable(paymentMethods);
            await migrator.createTable(payments);
            await migrator.createTable(paymentLines);
            await migrator.createTable(paymentAllocations);
            await migrator.createTable(paymentReceipts);
            await migrator.createTable(memberAdvances);
            await migrator.createTable(advanceAdjustments);
            await migrator.createTable(paymentReversals);
            await migrator.createTable(paymentRefunds);

            await _createV12Indexes();
          }

          // Version 12 -> Version 13
          if (from < 13) {
            await migrator.createTable(financialYears);
            await migrator.createTable(financialPeriods);
            await migrator.createTable(accountGroups);
            await migrator.createTable(chartOfAccounts);
            await migrator.createTable(journalEntries);
            await migrator.createTable(journalEntryLines);
            await migrator.createTable(accountingMappings);
            await migrator.createTable(accountPeriodClosures);
            await migrator.createTable(accountPeriodReopenings);
            await migrator.createTable(taxConfigurations);
            await migrator.createTable(taxTransactions);
            await migrator.createTable(cashBankAccounts);
            await migrator.createTable(cashBankTransactions);
            await migrator.createTable(expenseCategories);
            await migrator.createTable(expenses);
            await migrator.createTable(expenseApprovals);
            await migrator.createTable(expensePayments);
            await migrator.createTable(bankReconciliations);
            await migrator.createTable(bankReconciliationItems);
            await migrator.createTable(cashReconciliations);

            await _createV13Indexes();
          }

          // Version 13 -> Version 14 (Phase 12: Group 12 System Infrastructure)
          if (from < 14) {
            await migrator.createTable(notifications);
            await migrator.createTable(notificationReads);
            await migrator.createTable(attachments);
            await migrator.createTable(applicationLogs);
            await migrator.createTable(reportExports);
            await migrator.createTable(dashboardCache);
            await migrator.createTable(dataArchives);

            await _createV14Indexes();
          }

          // Version 14 -> Version 15 (Phase 13: Backup & Restore)
          if (from < 15) {
            await migrator.createTable(securityKeyMetadata);
            await migrator.createTable(schemaMigrations);
            await migrator.createTable(backupHistory);
            await migrator.createTable(restoreHistory);
            await migrator.createTable(scheduledBackupConfigs);

            await _createV15Indexes();
          }
        },
      );

  Future<void> _createV4Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_staff_users_login_normalized
      ON staff_users(login_id_normalized)
      WHERE login_id_normalized IS NOT NULL
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_user_sessions_user_active
      ON user_sessions(user_id, is_active)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_user_sessions_one_active
      ON user_sessions(user_id)
      WHERE is_active = 1
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_login_attempts_normalized_time
      ON login_attempts(normalized_login_id, attempted_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_login_attempts_user
      ON login_attempts(user_id)
    ''');
  }

  Future<void> _createV5Indexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_password_history_user_time
      ON password_history(user_id, created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_audit_logs_entity
      ON audit_logs(entity_type, entity_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_audit_logs_actor_time
      ON audit_logs(actor_user_id, created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at
      ON audit_logs(created_at)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_system_setting_versions_key_ver
      ON system_setting_versions(setting_id, version)
    ''');
  }

  Future<void> _createV6Indexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_members_full_name
      ON members(full_name)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_members_category_status
      ON members(current_category_id, status)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_member_contacts_member_active
      ON member_contacts(member_id, is_active)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_member_contacts_one_primary
      ON member_contacts(member_id)
      WHERE is_primary = 1 AND is_active = 1
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_member_contacts_phone
      ON member_contacts(phone_number)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_member_documents_member
      ON member_documents(member_id, is_active)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_member_category_history_eff
      ON member_category_history(member_id, effective_from_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_member_status_history_member
      ON member_status_history(member_id, effective_date)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_member_qr_one_active
      ON member_qr_credentials(member_id)
      WHERE is_active = 1
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_member_qr_version
      ON member_qr_credentials(member_id, qr_version)
    ''');
  }

  Future<void> _createV7Indexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_approval_requests_status
      ON approval_requests(status, requested_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_approval_requests_source
      ON approval_requests(source_type, source_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_meal_rates_eff
      ON meal_rates(member_category_id, meal_type_id, effective_from_date)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_meal_sessions_date_type
      ON meal_sessions(session_date, meal_type_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_meal_sessions_status
      ON meal_sessions(status, session_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_permanent_guests_mobile
      ON permanent_guests(mobile_number)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_guest_visits_sponsor_date
      ON guest_visits(sponsor_member_id, visit_start_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_guest_visits_status_end
      ON guest_visits(status, visit_end_date)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_guest_visit_meal_types_uq
      ON guest_visit_meal_types(guest_visit_id, meal_type_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_guest_attendance_one_valid
      ON guest_meal_attendance(guest_visit_id, meal_session_id)
      WHERE status = 'VALID'
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_guest_attendance_date
      ON guest_meal_attendance(attendance_date, status)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_guest_invoice_lines_att_uq
      ON guest_invoice_lines(guest_attendance_id)
      WHERE is_reversed = 0
    ''');
  }

  Future<void> _createV8Indexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_approval_actions_req
      ON approval_actions(approval_request_id, acted_at)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_member_attendance_one_valid
      ON member_meal_attendance(meal_session_id, member_id)
      WHERE status = 'VALID'
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_member_attendance_member_time
      ON member_meal_attendance(member_id, recorded_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_member_attendance_session_status
      ON member_meal_attendance(meal_session_id, status)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_attendance_corrections_target
      ON attendance_corrections(target_attendance_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_attendance_corrections_member
      ON attendance_corrections(member_id, corrected_at)
    ''');
  }

  Future<void> _createV9Indexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_inventory_items_cat_active
      ON inventory_items(category_id, is_active)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_stock_req_items_uq
      ON stock_requisition_items(requisition_id, inventory_item_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_recipes_dish_version
      ON recipes(dish_id, version_number)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_recipes_one_current
      ON recipes(dish_id)
      WHERE is_current = 1
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_recipe_ingredients_uq
      ON recipe_ingredients(recipe_id, inventory_item_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_weekly_template_items_uq
      ON weekly_menu_template_items(template_id, day_of_week, meal_type_id, dish_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_daily_menus_date_meal
      ON daily_menus(menu_date, meal_type_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_daily_menu_items_uq
      ON daily_menu_items(daily_menu_id, dish_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_meal_prep_items_uq
      ON meal_preparation_items(preparation_id, dish_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_meal_prep_ingredients_item
      ON meal_preparation_ingredients(preparation_item_id, inventory_item_id)
    ''');
  }

  Future<void> _createV10Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_unit_conversions_uq
      ON unit_conversions(from_unit_id, to_unit_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_supplier_items_uq
      ON supplier_items(supplier_id, inventory_item_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_supplier_price_eff
      ON supplier_price_history(supplier_item_id, effective_from_date)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_po_items_uq
      ON purchase_order_items(purchase_order_id, inventory_item_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_po_revisions_uq
      ON purchase_order_revisions(purchase_order_id, revision_no)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_quality_inspections_src
      ON quality_inspections(source_type, source_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_inv_batches_fifo
      ON inventory_batches(inventory_item_id, location_id, batch_status, received_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_inv_batches_expiry
      ON inventory_batches(expiry_date)
      WHERE remaining_qty_scaled > 0
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_stock_ledger_item_loc
      ON stock_ledger(inventory_item_id, location_id, created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_stock_ledger_batch
      ON stock_ledger(batch_id, created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_stock_ledger_source
      ON stock_ledger(source_type, source_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_supplier_invoices_uq
      ON supplier_invoices(supplier_id, invoice_no)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_supplier_pay_alloc_uq
      ON supplier_payment_allocations(supplier_payment_id, supplier_invoice_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_stock_transfer_items_uq
      ON stock_transfer_items(stock_transfer_id, inventory_item_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_physical_count_items_uq
      ON physical_stock_count_items(physical_stock_count_id, inventory_item_id)
    ''');
  }

  Future<void> _createV11Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_bar_item_prices_eff
      ON bar_item_prices(bar_item_id, effective_from_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_bar_sales_member_status
      ON bar_sales(member_id, status, sale_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_bar_sales_sold_at
      ON bar_sales(sold_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_bar_sale_items_sale
      ON bar_sale_items(bar_sale_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_bar_reversals_sale
      ON bar_transaction_reversals(bar_sale_id, bar_sale_item_id)
    ''');
  }

  Future<void> _createV12Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_monthly_bills_period_member_uq
      ON monthly_bills(billing_period_id, member_id)
      WHERE status != 'REVERSED'
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_monthly_bills_member_status
      ON monthly_bills(member_id, status)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_monthly_bill_lines_bill
      ON monthly_bill_lines(monthly_bill_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_monthly_bill_lines_source_uq
      ON monthly_bill_lines(source_type, source_id)
      WHERE source_type IN ('BAR_SALE', 'GUEST_ATTENDANCE', 'MEMBER_ATTENDANCE')
      AND is_reversed = 0
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_payments_member_date
      ON payments(member_id, payment_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_payments_guest_visit
      ON payments(guest_visit_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_payment_allocations_target
      ON payment_allocations(target_type, target_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_advance_adjustments_member
      ON advance_adjustments(member_id, created_at)
    ''');
  }

  Future<void> _createV13Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_journal_entries_source_uq
      ON journal_entries(source_type, source_id)
      WHERE source_type IS NOT NULL AND source_id IS NOT NULL
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_journal_entries_period_date
      ON journal_entries(financial_period_id, entry_date)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_journal_lines_entry
      ON journal_entry_lines(journal_entry_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_journal_lines_account
      ON journal_entry_lines(account_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_cash_bank_tx_acct_time
      ON cash_bank_transactions(cash_bank_account_id, transaction_at)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_cash_bank_tx_source_uq
      ON cash_bank_transactions(cash_bank_account_id, source_type, source_id)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_cash_recon_acct_date_uq
      ON cash_reconciliations(cash_bank_account_id, reconciliation_date)
    ''');

    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_bank_recon_acct_month_uq
      ON bank_reconciliations(cash_bank_account_id, period_month)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_expenses_date_status
      ON expenses(expense_date, status)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_tax_tx_source
      ON tax_transactions(source_type, source_id)
    ''');
  }

  Future<void> _createV14Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_notification_reads_uq
      ON notification_reads(notification_id, user_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_notifications_created
      ON notifications(created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_attachments_entity
      ON attachments(entity_type, entity_id)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_application_logs_level_time
      ON application_logs(level, created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_report_exports_user_time
      ON report_exports(exported_by, exported_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_data_archives_time
      ON data_archives(archived_at)
    ''');
  }

  Future<void> _createV15Indexes() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_security_key_metadata_uq
      ON security_key_metadata(key_alias, key_version)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_backup_history_created
      ON backup_history(created_at)
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_restore_history_created
      ON restore_history(created_at)
    ''');
  }
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'armess_database');
}
