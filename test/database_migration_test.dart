import 'dart:io';

import 'package:armess_app/core/database/app_database.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('V3 to V5 migration preserves existing data on an isolated copy',
      () async {
    final sourceFile = File(
      r'D:\ARMESS\Backups\armess_migration_test_v3.sqlite',
    );

    expect(sourceFile.existsSync(), isTrue);

    final tempDir = await Directory.systemTemp.createTemp('armess_mig_v3_v12_');
    final copyFile = File('${tempDir.path}${Platform.pathSeparator}test.sqlite');
    await sourceFile.copy(copyFile.path);

    final db = AppDatabase(
      executor: NativeDatabase.createInBackground(copyFile),
    );

    try {
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 15);

      final fkStatus = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkStatus.read<int>('foreign_keys'), 1);

      final departments = await db.select(db.departments).get();
      final roles = await db.select(db.userRoles).get();
      final staff = await db.select(db.staffUsers).get();

      expect(departments.length, 5);
      expect(roles.length, 2);
      expect(staff.length, 0);

      final integrity =
          await db.customSelect('PRAGMA integrity_check').getSingle();
      expect(integrity.read<String>('integrity_check'), 'ok');

      const expectedTables = [
        'user_sessions',
        'login_attempts',
        'user_security_settings',
        'id_sequences',
        'password_history',
        'audit_logs',
        'system_settings',
        'system_setting_versions',
        'member_categories',
        'members',
        'member_contacts',
        'member_sensitive_profiles',
        'member_documents',
        'member_category_history',
        'member_status_history',
        'member_qr_credentials',
        'approval_requests',
        'meal_types',
        'meal_rates',
        'meal_sessions',
        'guest_policies',
        'permanent_guests',
        'guest_visits',
        'guest_visit_meal_types',
        'guest_qr_credentials',
        'guest_meal_attendance',
        'guest_attendance_corrections',
        'guest_invoices',
        'guest_invoice_lines',
        'approval_rules',
        'approval_actions',
        'member_meal_attendance',
        'attendance_corrections',
        'inventory_categories',
        'units',
        'storage_locations',
        'inventory_items',
        'stock_requisitions',
        'stock_requisition_items',
        'dish_categories',
        'dishes',
        'recipes',
        'recipe_ingredients',
        'weekly_menu_templates',
        'weekly_menu_template_items',
        'daily_menus',
        'daily_menu_items',
        'meal_preparations',
        'meal_preparation_items',
        'meal_preparation_ingredients',
        'meal_leftovers',
        'meal_wastage',
        'suppliers',
        'purchase_orders',
        'goods_receipts',
        'quality_inspections',
        'inventory_batches',
        'stock_ledger',
        'stock_fifo_allocations',
        'supplier_invoices',
        'supplier_payments',
        'stock_issues',
        'stock_transfers',
        'stock_transfer_receipts',
        'stock_returns',
        'supplier_returns',
        'stock_adjustments',
        'physical_stock_counts',
        'inventory_wastage',
        'inventory_alerts',
        'bar_categories',
        'bar_items',
        'bar_item_prices',
        'bar_eligibility_rules',
        'bar_complimentary_limits',
        'bar_sales',
        'bar_sale_items',
        'bar_payments',
        'bar_payment_allocations',
        'bar_transaction_discounts',
        'bar_complimentary_records',
        'bar_sale_batch_allocations',
        'bar_transaction_reversals',
        'bar_cash_reconciliations',
        'billing_policies',
        'billing_periods',
        'monthly_bills',
        'monthly_bill_lines',
        'payment_methods',
        'payments',
        'payment_lines',
        'payment_allocations',
        'payment_receipts',
        'member_advances',
        'advance_adjustments',
        'payment_reversals',
        'payment_refunds',
        'notifications',
        'notification_reads',
        'attachments',
        'application_logs',
        'report_exports',
        'dashboard_cache',
        'data_archives',
        'security_key_metadata',
        'schema_migrations',
        'backup_history',
        'restore_history',
        'scheduled_backup_configs',
      ];

      for (final table in expectedTables) {
        final result = await db.customSelect(
          '''
          SELECT COUNT(*) AS total
          FROM sqlite_master
          WHERE type = 'table' AND name = ?
          ''',
          variables: [Variable.withString(table)],
        ).getSingle();

        expect(result.read<int>('total'), 1, reason: 'Missing table $table');
      }
    } finally {
      await db.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  test('Fresh V12 database enables foreign keys and creates V4-V12 indexes',
      () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    try {
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 15);

      final fkStatus = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkStatus.read<int>('foreign_keys'), 1);

      const expectedIndexes = [
        'idx_staff_users_login_normalized',
        'idx_user_sessions_user_active',
        'idx_user_sessions_one_active',
        'idx_login_attempts_normalized_time',
        'idx_login_attempts_user',
        'idx_password_history_user_time',
        'idx_audit_logs_entity',
        'idx_audit_logs_actor_time',
        'idx_audit_logs_created_at',
        'idx_system_setting_versions_key_ver',
        'idx_members_full_name',
        'idx_members_category_status',
        'idx_member_contacts_member_active',
        'idx_member_contacts_one_primary',
        'idx_member_contacts_phone',
        'idx_member_documents_member',
        'idx_member_category_history_eff',
        'idx_member_status_history_member',
        'idx_member_qr_one_active',
        'idx_member_qr_version',
        'idx_approval_requests_status',
        'idx_approval_requests_source',
        'idx_meal_rates_eff',
        'idx_meal_sessions_date_type',
        'idx_meal_sessions_status',
        'idx_permanent_guests_mobile',
        'idx_guest_visits_sponsor_date',
        'idx_guest_visits_status_end',
        'idx_guest_visit_meal_types_uq',
        'idx_guest_attendance_one_valid',
        'idx_guest_attendance_date',
        'idx_guest_invoice_lines_att_uq',
        'idx_approval_actions_req',
        'idx_member_attendance_one_valid',
        'idx_member_attendance_member_time',
        'idx_member_attendance_session_status',
        'idx_attendance_corrections_target',
        'idx_attendance_corrections_member',
        'idx_inventory_items_cat_active',
        'idx_stock_req_items_uq',
        'idx_recipes_dish_version',
        'idx_recipes_one_current',
        'idx_recipe_ingredients_uq',
        'idx_weekly_template_items_uq',
        'idx_daily_menus_date_meal',
        'idx_daily_menu_items_uq',
        'idx_meal_prep_items_uq',
        'idx_meal_prep_ingredients_item',
        'idx_inv_batches_fifo',
        'idx_stock_ledger_item_loc',
        'idx_stock_ledger_batch',
        'idx_stock_ledger_source',
        'idx_supplier_invoices_uq',
        'idx_bar_item_prices_eff',
        'idx_bar_sales_member_status',
        'idx_bar_sales_sold_at',
        'idx_bar_sale_items_sale',
        'idx_bar_reversals_sale',
        'idx_monthly_bills_period_member_uq',
        'idx_monthly_bills_member_status',
        'idx_monthly_bill_lines_source_uq',
        'idx_payments_member_date',
        'idx_payment_allocations_target',
        'idx_advance_adjustments_member',
        'idx_journal_entries_source_uq',
        'idx_journal_entries_period_date',
        'idx_journal_lines_entry',
        'idx_journal_lines_account',
        'idx_cash_bank_tx_acct_time',
        'idx_cash_bank_tx_source_uq',
        'idx_cash_recon_acct_date_uq',
        'idx_bank_recon_acct_month_uq',
        'idx_expenses_date_status',
        'idx_tax_tx_source',
        'idx_notification_reads_uq',
        'idx_notifications_created',
        'idx_attachments_entity',
        'idx_application_logs_level_time',
        'idx_report_exports_user_time',
        'idx_data_archives_time',
        'idx_security_key_metadata_uq',
        'idx_backup_history_created',
        'idx_restore_history_created',
      ];

      for (final indexName in expectedIndexes) {
        final result = await db.customSelect(
          '''
          SELECT COUNT(*) AS total
          FROM sqlite_master
          WHERE type = 'index' AND name = ?
          ''',
          variables: [Variable.withString(indexName)],
        ).getSingle();

        expect(result.read<int>('total'), 1, reason: 'Missing $indexName');
      }
    } finally {
      await db.close();
    }
  });
}
