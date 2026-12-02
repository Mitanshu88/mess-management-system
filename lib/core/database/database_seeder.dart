import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

class DatabaseSeeder {
  static const Uuid _uuid = Uuid();

  static Future<void> seedInitialData(AppDatabase db) async {
    final now = DateTime.now().toUtc();

    await db.batch((batch) {
      // Operational departments
      batch.insertAll(
        db.departments,
        [
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'KITCHEN',
            departmentName: 'Kitchen Management',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'GROCERY',
            departmentName: 'Grocery Management',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'BAR',
            departmentName: 'Bar Management',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'FINANCE',
            departmentName: 'Finance & Accounts',
          ),
          DepartmentsCompanion.insert(
            id: _uuid.v4(),
            departmentCode: 'ADMINISTRATION',
            departmentName: 'Administration',
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Approved application login roles
      batch.insertAll(
        db.userRoles,
        [
          UserRolesCompanion.insert(
            id: _uuid.v4(),
            roleCode: 'SUPER_ADMIN',
            roleName: 'Super Administrator',
            isSystemRole: const Value(true),
          ),
          UserRolesCompanion.insert(
            id: _uuid.v4(),
            roleCode: 'ADMIN',
            roleName: 'Administrator',
            isSystemRole: const Value(true),
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default security & authentication settings
      batch.insertAll(
        db.systemSettings,
        [
          SystemSettingsCompanion.insert(
            id: _uuid.v4(),
            settingKey: 'auth.max_failed_attempts',
            category: 'SECURITY',
            settingValue: '5',
            valueType: 'INT',
            description: const Value(
              'Maximum consecutive failed login attempts before lockout.',
            ),
            updatedAt: now,
          ),
          SystemSettingsCompanion.insert(
            id: _uuid.v4(),
            settingKey: 'auth.lock_duration_minutes',
            category: 'SECURITY',
            settingValue: '15',
            valueType: 'INT',
            description: const Value(
              'Duration in minutes an account stays locked after failed attempts.',
            ),
            updatedAt: now,
          ),
          SystemSettingsCompanion.insert(
            id: _uuid.v4(),
            settingKey: 'auth.inactivity_timeout_minutes',
            category: 'SECURITY',
            settingValue: '30',
            valueType: 'INT',
            description: const Value(
              'Session inactivity timeout in minutes.',
            ),
            updatedAt: now,
          ),
          SystemSettingsCompanion.insert(
            id: _uuid.v4(),
            settingKey: 'auth.session_duration_hours',
            category: 'SECURITY',
            settingValue: '8',
            valueType: 'INT',
            description: const Value(
              'Maximum absolute session lifetime in hours.',
            ),
            updatedAt: now,
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Centralized business ID sequences
      batch.insertAll(
        db.idSequences,
        [
          IdSequencesCompanion.insert(
            prefix: 'MEM',
            padLength: 4,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'GST',
            padLength: 4,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'SUP',
            padLength: 4,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'BAR',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'PO',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'GRN',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'BILL',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'RCP',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'JE',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'GINV',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'DISH',
            padLength: 4,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'REQ',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'ITEM',
            padLength: 5,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'QI',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'ISS',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'TRF',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'TREC',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'RET',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'SRET',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'ADJ',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'CNT',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'WST',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'SPAY',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'BITEM',
            padLength: 4,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'BREV',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'REF',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'JRN',
            padLength: 6,
            updatedAt: now,
          ),
          IdSequencesCompanion.insert(
            prefix: 'EXP',
            padLength: 6,
            updatedAt: now,
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default member categories
      batch.insertAll(
        db.memberCategories,
        [
          MemberCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'OFFICER',
            name: 'Officer',
            description: const Value('Commissioned Officers'),
            createdAt: now,
            updatedAt: now,
          ),
          MemberCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'STAFF',
            name: 'Staff Member',
            description: const Value('Permanent Mess / Unit Staff'),
            createdAt: now,
            updatedAt: now,
          ),
          MemberCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'GUEST_RESIDENT',
            name: 'Resident Trainee',
            description: const Value('Temporary Attached Personnel'),
            createdAt: now,
            updatedAt: now,
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default meal types
      batch.insertAll(
        db.mealTypes,
        [
          MealTypesCompanion.insert(
            id: _uuid.v4(),
            code: 'BREAKFAST',
            name: 'Breakfast',
            defaultStartTime: '07:30',
            defaultEndTime: '09:30',
            displayOrder: 1,
          ),
          MealTypesCompanion.insert(
            id: _uuid.v4(),
            code: 'LUNCH',
            name: 'Lunch',
            defaultStartTime: '12:30',
            defaultEndTime: '14:30',
            displayOrder: 2,
          ),
          MealTypesCompanion.insert(
            id: _uuid.v4(),
            code: 'EVENING_TEA',
            name: 'Evening Tea',
            defaultStartTime: '16:30',
            defaultEndTime: '17:30',
            displayOrder: 3,
          ),
          MealTypesCompanion.insert(
            id: _uuid.v4(),
            code: 'DINNER',
            name: 'Dinner',
            defaultStartTime: '19:30',
            defaultEndTime: '21:30',
            displayOrder: 4,
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default guest policy
      batch.insert(
        db.guestPolicies,
        GuestPoliciesCompanion.insert(
          id: _uuid.v4(),
          maxDailyGuestsPerMember: 4,
          maxDailyTotalGuests: 40,
          effectiveFromDate: '2026-01-01',
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );

      // Default central approval rules
      batch.insertAll(
        db.approvalRules,
        [
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'GUEST_LIMIT_OVERRIDE',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'ATTENDANCE_CORRECTION',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'SESSION_REOPEN',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'STOCK_REQUISITION',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'PURCHASE_ORDER',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'STOCK_ADJUSTMENT',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'STOCK_DISPOSAL',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BAR_DISCOUNT',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BAR_PRICE_OVERRIDE',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BAR_COMPLIMENTARY',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BAR_ELIGIBILITY_OVERRIDE',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BAR_REVERSAL',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BILL_ADJUSTMENT',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'BILL_REVERSAL',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'PAYMENT_REVERSAL',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'PAYMENT_REFUND',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'EXPENSE_APPROVAL',
          ),
          ApprovalRulesCompanion.insert(
            id: _uuid.v4(),
            actionType: 'PERIOD_REOPEN',
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default inventory categories (9 approved defaults)
      batch.insertAll(
        db.inventoryCategories,
        [
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'RICE_GRAINS',
            name: 'Rice & Grains',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'PULSES_LENTILS',
            name: 'Pulses & Lentils',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'VEGETABLES',
            name: 'Vegetables',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'FRUITS',
            name: 'Fruits',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'DAIRY',
            name: 'Dairy',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'SPICES_MASALAS',
            name: 'Spices & Masalas',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'OILS_GHEE',
            name: 'Oils & Ghee',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'SUGAR_SWEETENERS',
            name: 'Sugar & Sweeteners',
            isDefault: const Value(true),
          ),
          InventoryCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'OTHER',
            name: 'Other',
            isDefault: const Value(true),
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default units
      batch.insertAll(
        db.units,
        [
          UnitsCompanion.insert(id: _uuid.v4(), code: 'KG', name: 'Kilogram'),
          UnitsCompanion.insert(id: _uuid.v4(), code: 'GM', name: 'Gram'),
          UnitsCompanion.insert(id: _uuid.v4(), code: 'LTR', name: 'Litre'),
          UnitsCompanion.insert(id: _uuid.v4(), code: 'ML', name: 'Millilitre'),
          UnitsCompanion.insert(id: _uuid.v4(), code: 'PCS', name: 'Pieces'),
          UnitsCompanion.insert(id: _uuid.v4(), code: 'BTL', name: 'Bottle'),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default storage locations
      batch.insertAll(
        db.storageLocations,
        [
          StorageLocationsCompanion.insert(
            id: _uuid.v4(),
            code: 'MAIN_GROCERY',
            name: 'Main Grocery Store',
            locationType: 'MAIN_GROCERY',
          ),
          StorageLocationsCompanion.insert(
            id: _uuid.v4(),
            code: 'KITCHEN_STORE',
            name: 'Kitchen Store',
            locationType: 'KITCHEN',
          ),
          StorageLocationsCompanion.insert(
            id: _uuid.v4(),
            code: 'BAR_STORE',
            name: 'Bar Store',
            locationType: 'BAR',
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default dish categories
      batch.insertAll(
        db.dishCategories,
        [
          DishCategoriesCompanion.insert(id: _uuid.v4(), name: 'Main Course'),
          DishCategoriesCompanion.insert(id: _uuid.v4(), name: 'Breakfast'),
          DishCategoriesCompanion.insert(id: _uuid.v4(), name: 'Snacks & Tea'),
          DishCategoriesCompanion.insert(id: _uuid.v4(), name: 'Desserts'),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default bar categories & complimentary limits
      batch.insertAll(
        db.barCategories,
        [
          BarCategoriesCompanion.insert(id: _uuid.v4(), name: 'Spirits'),
          BarCategoriesCompanion.insert(id: _uuid.v4(), name: 'Beer & Wine'),
          BarCategoriesCompanion.insert(id: _uuid.v4(), name: 'Beverages'),
          BarCategoriesCompanion.insert(id: _uuid.v4(), name: 'Snacks'),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      batch.insert(
        db.barComplimentaryLimits,
        BarComplimentaryLimitsCompanion.insert(
          id: _uuid.v4(),
          maxDailyComplimentaryPaise: 500000, // ₹5,000
          maxMonthlyComplimentaryPaise: 5000000, // ₹50,000
          effectiveFromDate: '2026-01-01',
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );

      // Default payment methods (central payment architecture)
      batch.insertAll(
        db.paymentMethods,
        [
          PaymentMethodsCompanion.insert(
            id: _uuid.v4(),
            code: 'CASH',
            name: 'Cash',
          ),
          PaymentMethodsCompanion.insert(
            id: _uuid.v4(),
            code: 'ONLINE',
            name: 'Online / UPI',
          ),
          PaymentMethodsCompanion.insert(
            id: _uuid.v4(),
            code: 'BANK_TRANSFER',
            name: 'Bank Transfer',
          ),
          PaymentMethodsCompanion.insert(
            id: _uuid.v4(),
            code: 'CHEQUE',
            name: 'Cheque',
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      // Default billing policy (actual calendar days)
      batch.insert(
        db.billingPolicies,
        BillingPoliciesCompanion.insert(
          id: _uuid.v4(),
          effectiveFromDate: '2026-01-01',
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });

    // Seed default meal rates for each (category, mealType) if empty
    final existingRates = await db.select(db.mealRates).get();
    if (existingRates.isEmpty) {
      final categories = await db.select(db.memberCategories).get();
      final mealTypes = await db.select(db.mealTypes).get();

      const defaultMemberPaise = {
        'BREAKFAST': 5000,
        'LUNCH': 9000,
        'EVENING_TEA': 2500,
        'DINNER': 9000,
      };
      const defaultGuestPaise = {
        'BREAKFAST': 8000,
        'LUNCH': 13000,
        'EVENING_TEA': 4000,
        'DINNER': 13000,
      };

      await db.batch((batch) {
        for (final cat in categories) {
          for (final meal in mealTypes) {
            batch.insert(
              db.mealRates,
              MealRatesCompanion.insert(
                id: _uuid.v4(),
                memberCategoryId: cat.id,
                mealTypeId: meal.id,
                memberRatePaise: defaultMemberPaise[meal.code] ?? 5000,
                guestRatePaise: defaultGuestPaise[meal.code] ?? 8000,
                effectiveFromDate: '2026-01-01',
                createdAt: now,
              ),
              mode: InsertMode.insertOrIgnore,
            );
          }
        }
      });
    }

    await _seedFinanceFoundation(db, now);
  }

  static Future<void> _seedFinanceFoundation(
    AppDatabase db,
    DateTime now,
  ) async {
    final existingGroups = await db.select(db.accountGroups).get();
    if (existingGroups.isEmpty) {
      final gAsset = _uuid.v4();
      final gLiab = _uuid.v4();
      final gEq = _uuid.v4();
      final gInc = _uuid.v4();
      final gExp = _uuid.v4();

      await db.batch((batch) {
        batch.insertAll(db.accountGroups, [
          AccountGroupsCompanion.insert(
            id: gAsset,
            code: 'ASSET',
            name: 'Assets',
            groupType: 'ASSET',
            normalBalance: 'DEBIT',
            displayOrder: const Value(1),
            isSystem: const Value(true),
          ),
          AccountGroupsCompanion.insert(
            id: gLiab,
            code: 'LIABILITY',
            name: 'Liabilities',
            groupType: 'LIABILITY',
            normalBalance: 'CREDIT',
            displayOrder: const Value(2),
            isSystem: const Value(true),
          ),
          AccountGroupsCompanion.insert(
            id: gEq,
            code: 'EQUITY',
            name: 'Equity & Capital',
            groupType: 'EQUITY',
            normalBalance: 'CREDIT',
            displayOrder: const Value(3),
            isSystem: const Value(true),
          ),
          AccountGroupsCompanion.insert(
            id: gInc,
            code: 'INCOME',
            name: 'Income',
            groupType: 'INCOME',
            normalBalance: 'CREDIT',
            displayOrder: const Value(4),
            isSystem: const Value(true),
          ),
          AccountGroupsCompanion.insert(
            id: gExp,
            code: 'EXPENSE',
            name: 'Expenses',
            groupType: 'EXPENSE',
            normalBalance: 'DEBIT',
            displayOrder: const Value(5),
            isSystem: const Value(true),
          ),
        ]);

        final accounts = <({
          String id,
          String code,
          String name,
          String groupId,
          String normal,
        })>[
          (id: _uuid.v4(), code: '1001', name: 'Cash in Hand', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '1002', name: 'Main Bank Account', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '1003', name: 'Online Clearing Account', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '1004', name: 'Cheque Clearing Account', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '1101', name: 'Member Receivables', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '1102', name: 'Guest Receivables', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '1201', name: 'Inventory Asset', groupId: gAsset, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '2001', name: 'Supplier Payables', groupId: gLiab, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '2101', name: 'Member Advances', groupId: gLiab, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '2201', name: 'Tax Payable', groupId: gLiab, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '3001', name: 'Mess Capital & Surplus', groupId: gEq, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '4001', name: 'Mess & Meal Income', groupId: gInc, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '4002', name: 'Guest Meal Income', groupId: gInc, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '4003', name: 'Bar Sales Income', groupId: gInc, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '4004', name: 'Other Mess Income', groupId: gInc, normal: 'CREDIT'),
          (id: _uuid.v4(), code: '5001', name: 'Cost of Goods Sold', groupId: gExp, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '5002', name: 'Utilities & Electricity', groupId: gExp, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '5003', name: 'Kitchen Fuel & Gas', groupId: gExp, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '5004', name: 'Maintenance & Repairs', groupId: gExp, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '5005', name: 'Staff & Admin Expenses', groupId: gExp, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '5006', name: 'Inventory Wastage & Adjustments', groupId: gExp, normal: 'DEBIT'),
          (id: _uuid.v4(), code: '5007', name: 'Cash Variance & Write-offs', groupId: gExp, normal: 'DEBIT'),
        ];

        final byCode = {for (final a in accounts) a.code: a.id};

        batch.insertAll(db.chartOfAccounts, [
          for (final a in accounts)
            ChartOfAccountsCompanion.insert(
              id: a.id,
              accountCode: a.code,
              accountName: a.name,
              accountGroupId: a.groupId,
              normalBalance: a.normal,
              isSystemAccount: const Value(true),
              createdAt: now,
            ),
        ]);

        batch.insertAll(db.cashBankAccounts, [
          CashBankAccountsCompanion.insert(
            id: _uuid.v4(),
            code: 'CASH_MAIN',
            name: 'Main Cash Counter',
            accountType: 'CASH',
            coaAccountId: byCode['1001']!,
            createdAt: now,
          ),
          CashBankAccountsCompanion.insert(
            id: _uuid.v4(),
            code: 'BANK_MAIN',
            name: 'Main Bank Account',
            accountType: 'BANK',
            coaAccountId: byCode['1002']!,
            createdAt: now,
          ),
          CashBankAccountsCompanion.insert(
            id: _uuid.v4(),
            code: 'ONLINE_CLEARING',
            name: 'Online / UPI Clearing',
            accountType: 'ONLINE_CLEARING',
            coaAccountId: byCode['1003']!,
            createdAt: now,
          ),
          CashBankAccountsCompanion.insert(
            id: _uuid.v4(),
            code: 'CHEQUE_CLEARING',
            name: 'Cheque Clearing',
            accountType: 'CHEQUE_CLEARING',
            coaAccountId: byCode['1004']!,
            createdAt: now,
          ),
        ]);

        final mappings = <({
          String code,
          String name,
          String dr,
          String cr,
        })>[
          (code: 'BILL_FINALISATION', name: 'Member Bill Finalisation', dr: '1101', cr: '4001'),
          (code: 'PAYMENT_CASH', name: 'Member Payment (Cash)', dr: '1001', cr: '1101'),
          (code: 'PAYMENT_ONLINE', name: 'Member Payment (Online)', dr: '1003', cr: '1101'),
          (code: 'PAYMENT_BANK_TRANSFER', name: 'Member Payment (Bank Transfer)', dr: '1002', cr: '1101'),
          (code: 'PAYMENT_CHEQUE', name: 'Member Payment (Cheque)', dr: '1004', cr: '1101'),
          (code: 'GUEST_BILLING', name: 'Guest Invoice Billing', dr: '1102', cr: '4002'),
          (code: 'GUEST_PAYMENT', name: 'Guest Payment Receipt', dr: '1001', cr: '1102'),
          (code: 'BAR_SALE_DIRECT', name: 'Bar Direct Sale', dr: '1001', cr: '4003'),
          (code: 'BAR_SALE_MEMBER_ACCOUNT', name: 'Bar Member Account Sale', dr: '1101', cr: '4003'),
          (code: 'SUPPLIER_PURCHASE', name: 'Supplier Purchase / GRN', dr: '1201', cr: '2001'),
          (code: 'SUPPLIER_PAYMENT', name: 'Supplier Payment', dr: '2001', cr: '1002'),
          (code: 'EXPENSE_ACCRUAL', name: 'Expense Approval Accrual', dr: '5005', cr: '2001'),
          (code: 'EXPENSE_PAYMENT', name: 'Expense Cash/Bank Payment', dr: '5005', cr: '1001'),
          (code: 'PAYMENT_REFUND', name: 'Member Payment Refund', dr: '2101', cr: '1001'),
          (code: 'PAYMENT_REVERSAL', name: 'Payment Reversal', dr: '1101', cr: '1001'),
          (code: 'MEMBER_ADVANCE', name: 'Member Advance Receipt', dr: '1001', cr: '2101'),
          (code: 'ADVANCE_APPLICATION', name: 'Member Advance Applied to Bill', dr: '2101', cr: '1101'),
          (code: 'STOCK_CONSUMPTION', name: 'Kitchen / Bar Stock Consumption', dr: '5001', cr: '1201'),
          (code: 'STOCK_WASTAGE', name: 'Inventory Wastage / Write-off', dr: '5006', cr: '1201'),
        ];

        batch.insertAll(db.accountingMappings, [
          for (final m in mappings)
            AccountingMappingsCompanion.insert(
              id: _uuid.v4(),
              eventCode: m.code,
              eventName: m.name,
              debitAccountId: byCode[m.dr]!,
              creditAccountId: byCode[m.cr]!,
              updatedAt: now,
            ),
        ]);

        batch.insertAll(db.expenseCategories, [
          ExpenseCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'UTILITIES',
            name: 'Utilities & Electricity',
            expenseAccountId: byCode['5002']!,
            approvalThresholdPaise: const Value(500000),
          ),
          ExpenseCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'FUEL_GAS',
            name: 'Kitchen Fuel & Gas',
            expenseAccountId: byCode['5003']!,
            approvalThresholdPaise: const Value(500000),
          ),
          ExpenseCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'MAINTENANCE',
            name: 'Maintenance & Repairs',
            expenseAccountId: byCode['5004']!,
            approvalThresholdPaise: const Value(300000),
          ),
          ExpenseCategoriesCompanion.insert(
            id: _uuid.v4(),
            code: 'ADMIN',
            name: 'Staff & Admin Expenses',
            expenseAccountId: byCode['5005']!,
            approvalThresholdPaise: const Value(200000),
          ),
        ]);

        batch.insertAll(db.taxConfigurations, [
          TaxConfigurationsCompanion.insert(
            id: _uuid.v4(),
            taxCode: 'GST_5',
            taxName: 'GST 5%',
            rateBps: 500,
            effectiveFromDate: '2026-04-01',
            taxAccountId: byCode['2201']!,
            appliesToModule: const Value('ALL'),
            isActive: const Value(false),
            createdAt: now,
          ),
          TaxConfigurationsCompanion.insert(
            id: _uuid.v4(),
            taxCode: 'GST_18',
            taxName: 'GST 18%',
            rateBps: 1800,
            effectiveFromDate: '2026-04-01',
            taxAccountId: byCode['2201']!,
            appliesToModule: const Value('BAR'),
            isActive: const Value(false),
            createdAt: now,
          ),
        ]);
      });
    }

    // Ensure current Indian Financial Year (Apr 1 - Mar 31) exists
    final existingYears = await db.select(db.financialYears).get();
    if (existingYears.isEmpty) {
      final istNow = now.add(const Duration(hours: 5, minutes: 30));
      final fyStartYear = istNow.month >= 4 ? istNow.year : istNow.year - 1;
      final fyEndYear = fyStartYear + 1;
      final fyCode =
          'FY$fyStartYear-${(fyEndYear % 100).toString().padLeft(2, '0')}';
      final fyId = _uuid.v4();

      await db.into(db.financialYears).insert(
            FinancialYearsCompanion.insert(
              id: fyId,
              code: fyCode,
              name: 'Financial Year $fyStartYear-${(fyEndYear % 100).toString().padLeft(2, '0')}',
              startDate: '$fyStartYear-04-01',
              endDate: '$fyEndYear-03-31',
              createdAt: now,
            ),
          );

      await db.batch((batch) {
        for (var i = 0; i < 12; i++) {
          final m = ((3 + i) % 12) + 1; // 4..12, 1..3
          final y = m >= 4 ? fyStartYear : fyEndYear;
          final days = DateTime(y, m + 1, 0).day;
          final ym = '$y-${m.toString().padLeft(2, '0')}';
          batch.insert(
            db.financialPeriods,
            FinancialPeriodsCompanion.insert(
              id: _uuid.v4(),
              financialYearId: fyId,
              periodMonth: ym,
              periodNumber: i + 1,
              startDate: '$ym-01',
              endDate: '$ym-${days.toString().padLeft(2, '0')}',
            ),
          );
        }
      });
    }
  }
}