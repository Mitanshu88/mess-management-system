import 'package:armess_app/core/database/app_database.dart';
import 'package:armess_app/core/database/database_seeder.dart';
import 'package:armess_app/core/security/crypto_service.dart';
import 'package:armess_app/core/utilities/date_utilities.dart';
import 'package:armess_app/features/auth/data/auth_repository.dart';
import 'package:armess_app/features/bar/data/bar_repository.dart';
import 'package:armess_app/features/bar/domain/bar_models.dart';
import 'package:armess_app/features/billing/data/billing_repository.dart';
import 'package:armess_app/features/finance/data/accounting_repository.dart';
import 'package:armess_app/features/finance/data/finance_operations_repository.dart';
import 'package:armess_app/features/finance/data/finance_reports_repository.dart';
import 'package:armess_app/features/finance/domain/finance_models.dart';
import 'package:armess_app/features/inventory/data/inventory_repository.dart';
import 'package:armess_app/features/members/data/member_repository.dart';
import 'package:armess_app/features/payments/data/payment_repository.dart';
import 'package:armess_app/features/payments/domain/payment_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestKeyStore implements KeyMaterialStore {
  final Map<String, String> _keys = {};

  @override
  Future<String?> readKey(String keyName) async => _keys[keyName];

  @override
  Future<void> writeKey(String keyName, String base64Value) async {
    _keys[keyName] = base64Value;
  }
}

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late MemberRepository memberRepo;
  late InventoryRepository invRepo;
  late BarRepository barRepo;
  late PaymentRepository payRepo;
  late BillingRepository billRepo;
  late AccountingRepository acctRepo;
  late FinanceOperationsRepository finOpsRepo;
  late FinanceReportsRepository finRepRepo;
  late String superAdminId;
  late String adminId;
  late String memberId;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    final crypto = CryptoService(keyStore: _TestKeyStore());
    authRepo = AuthRepository(db);
    memberRepo = MemberRepository(db, cryptoService: crypto);
    acctRepo = AccountingRepository(db);
    invRepo = InventoryRepository(db, accountingRepository: acctRepo);
    payRepo = PaymentRepository(db, accountingRepository: acctRepo);
    barRepo = BarRepository(
      db,
      inventoryRepository: invRepo,
      paymentRepository: payRepo,
      accountingRepository: acctRepo,
    );
    billRepo = BillingRepository(
      db,
      paymentRepository: payRepo,
      accountingRepository: acctRepo,
    );
    finOpsRepo = FinanceOperationsRepository(
      db,
      accountingRepository: acctRepo,
    );
    finRepRepo = FinanceReportsRepository(db);

    await DatabaseSeeder.seedInitialData(db);
    await authRepo.createInitialSuperAdmin(
      loginId: 'root.admin',
      fullName: 'Root Admin',
      password: 'StrongPass1!',
    );
    final superLogin = await authRepo.authenticate(
      loginId: 'root.admin',
      password: 'StrongPass1!',
    );
    superAdminId = superLogin.userId!;

    adminId = await authRepo.createAdmin(
      createdByUserId: superAdminId,
      loginId: 'mess.admin',
      fullName: 'Mess Admin',
      password: 'StrongPass1!',
      requirePasswordChange: false,
    );

    final cats = await memberRepo.listCategories();
    final officerCatId = cats.firstWhere((c) => c.code == 'OFFICER').id;
    memberId = await memberRepo.createMember(
      createdByUserId: superAdminId,
      fullName: 'Col. Vikram Singh',
      categoryId: officerCatId,
      joiningDate: '2026-11-01',
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('validates journal balancing, duplicate prevention, COA protection, and counter-entry reversals', () async {
    final cashAcct = await (db.select(db.chartOfAccounts)
          ..where((a) => a.accountCode.equals('1001')))
        .getSingle();
    final incAcct = await (db.select(db.chartOfAccounts)
          ..where((a) => a.accountCode.equals('4004')))
        .getSingle();

    await expectLater(
      () => acctRepo.postJournal(
        entryDate: '2026-11-15',
        narration: 'Unbalanced test',
        postedByUserId: superAdminId,
        lines: [
          JournalLineInput(accountId: cashAcct.id, debitPaise: 10000),
          JournalLineInput(accountId: incAcct.id, creditPaise: 9000),
        ],
      ),
      throwsStateError,
    );

    final jId = await acctRepo.postJournal(
      entryDate: '2026-11-15',
      narration: 'Valid misc income',
      postedByUserId: superAdminId,
      sourceType: 'MANUAL_TEST',
      sourceId: 'SRC_1',
      lines: [
        JournalLineInput(accountId: cashAcct.id, debitPaise: 10000),
        JournalLineInput(accountId: incAcct.id, creditPaise: 10000),
      ],
    );

    await expectLater(
      () => acctRepo.postJournal(
        entryDate: '2026-11-15',
        narration: 'Duplicate source',
        postedByUserId: superAdminId,
        sourceType: 'MANUAL_TEST',
        sourceId: 'SRC_1',
        lines: [
          JournalLineInput(accountId: cashAcct.id, debitPaise: 10000),
          JournalLineInput(accountId: incAcct.id, creditPaise: 10000),
        ],
      ),
      throwsStateError,
    );

    final expenseGroup = await (db.select(db.accountGroups)
          ..where((g) => g.code.equals('EXPENSE')))
        .getSingle();
    final customAcctId = await acctRepo.createAccount(
      accountCode: '5099',
      accountName: 'Special Mess Event',
      accountGroupId: expenseGroup.id,
      actorUserId: superAdminId,
    );
    await acctRepo.postJournal(
      entryDate: '2026-11-16',
      narration: 'Used custom account',
      postedByUserId: superAdminId,
      lines: [
        JournalLineInput(accountId: customAcctId, debitPaise: 5000),
        JournalLineInput(accountId: cashAcct.id, creditPaise: 5000),
      ],
    );
    await expectLater(
      () => acctRepo.deleteAccount(
        accountId: customAcctId,
        actorUserId: superAdminId,
      ),
      throwsStateError,
    );

    await acctRepo.reverseJournalEntry(
      journalEntryId: jId,
      reversalDate: '2026-11-17',
      reason: 'Entered in error',
      actorUserId: superAdminId,
    );
    final tb = await finRepRepo.getTrialBalance();
    final totalDr = tb.fold<int>(0, (s, r) => s + r.totalDebitPaise);
    final totalCr = tb.fold<int>(0, (s, r) => s + r.totalCreditPaise);
    expect(totalDr, totalCr);
    final incRow = tb.firstWhere((r) => r.accountCode == '4004');
    expect(incRow.netBalancePaise, 0);
  });

  test('integrates Bar sale, Member billing/payment, Supplier invoice/payment, Expense approval/payment, Cash/Bank recon, and Period close/reopen', () async {
    final barStore = await (db.select(db.storageLocations)
          ..where((l) => l.code.equals('BAR_STORE')))
        .getSingle();
    final btlUnit = await (db.select(db.units)
          ..where((u) => u.code.equals('BTL')))
        .getSingle();
    final otherCat = await (db.select(db.inventoryCategories)
          ..where((c) => c.code.equals('OTHER')))
        .getSingle();

    final itemId = await invRepo.createInventoryItem(
      name: 'Single Malt',
      categoryId: otherCat.id,
      baseUnitId: btlUnit.id,
      defaultLocationId: barStore.id,
    );
    await db.transaction(
      () => invRepo.creditNewBatchInTx(
        inventoryItemId: itemId,
        locationId: barStore.id,
        batchNumber: 'B1',
        qtyScaled: 50000,
        unitCostPaise: 100000,
        movementType: 'RECEIPT',
        sourceType: 'GRN_ACCEPT',
        sourceId: 'grn-1',
        actorUserId: adminId,
      ),
    );

    final supplierId = await invRepo.createSupplier(
      name: 'Distillery Co',
      mobileNumber: '9876543210',
      createdByUserId: adminId,
    );
    final supInvId = await invRepo.createSupplierInvoice(
      supplierId: supplierId,
      invoiceNo: 'SINV-100',
      invoiceDate: '2026-11-02',
      dueDate: '2026-11-30',
      lines: [
        (
          poItemId: null,
          grnItemId: null,
          inventoryItemId: itemId,
          qtyScaled: 50000,
          unitPricePaise: 10000,
          taxAmountPaise: 0,
        ),
      ],
      createdByUserId: adminId,
    );
    await invRepo.recordSupplierPayment(
      supplierId: supplierId,
      paymentMethodCode: 'BANK_TRANSFER',
      paymentDate: '2026-11-05',
      amountPaise: 50000,
      invoiceAllocationsPaise: {supInvId: 50000},
      paidByUserId: adminId,
    );

    // Bar sale (Cash + Member Account)
    final barCats = await barRepo.listCategories();
    final barItemId = await barRepo.createBarItem(
      name: 'Single Malt Peg',
      categoryId: barCats.first.id,
      inventoryItemId: itemId,
      baseUnitId: btlUnit.id,
      initialSellingPricePaise: 50000,
      effectiveFromDate: '2026-11-01',
      actorUserId: adminId,
    );
    await barRepo.createBarSale(
      saleType: 'STANDARD',
      memberId: memberId,
      items: [BarSaleItemInput(barItemId: barItemId, quantityScaled: 20000)],
      directPayments: const [
        BarPaymentSplitInput(paymentMethodCode: 'CASH', amountPaise: 40000),
      ],
      memberAccountPaise: 60000,
      soldByUserId: adminId,
    );

    // Monthly bill finalisation & member payment
    final billIds = await billRepo.generateDraftBillsForMonth(
      periodMonth: '2026-11',
      actorUserId: adminId,
    );
    await billRepo.finaliseBill(
      billId: billIds.first,
      actorUserId: superAdminId,
    );
    await payRepo.postMemberPayment(
      memberId: memberId,
      lines: const [
        PaymentLineInput(paymentMethodCode: 'ONLINE', amountPaise: 60000),
      ],
      paymentDate: '2026-11-20',
      receivedByUserId: adminId,
    );

    // Expense creation, Super Admin override approval (above threshold), & payment
    final expCat = await (db.select(db.expenseCategories)
          ..where((c) => c.code.equals('ADMIN')))
        .getSingle();
    final expId = await finOpsRepo.createExpense(
      expenseCategoryId: expCat.id,
      expenseDate: '2026-11-18',
      vendorName: 'Stationery Mart',
      description: 'Registers and files',
      amountPaise: 250000,
      createdByUserId: adminId,
      submitForApproval: true,
    );
    await expectLater(
      () => finOpsRepo.decideExpense(
        expenseId: expId,
        approve: true,
        decidedByUserId: adminId,
      ),
      throwsStateError,
    );
    await finOpsRepo.decideExpense(
      expenseId: expId,
      approve: true,
      decidedByUserId: superAdminId,
      reason: 'Urgent office stationery',
    );
    final cashCb = await (db.select(db.cashBankAccounts)
          ..where((a) => a.code.equals('CASH_MAIN')))
        .getSingle();
    await finOpsRepo.payExpense(
      expenseId: expId,
      cashBankAccountId: cashCb.id,
      paymentMethodCode: 'CASH',
      paymentDate: '2026-11-19',
      paidByUserId: adminId,
    );

    // Daily Cash Reconciliation
    final cashAfter = await (db.select(db.cashBankAccounts)
          ..where((a) => a.id.equals(cashCb.id)))
        .getSingle();
    final reconDate = DateUtilities.todayIstIsoDate();
    await expectLater(
      () => finOpsRepo.reconcileDailyCash(
        cashBankAccountId: cashCb.id,
        reconciliationDate: reconDate,
        actualCountedPaise: cashAfter.currentBalancePaise - 100,
        reconciledByUserId: adminId,
      ),
      throwsArgumentError,
    );
    await finOpsRepo.reconcileDailyCash(
      cashBankAccountId: cashCb.id,
      reconciliationDate: reconDate,
      actualCountedPaise: cashAfter.currentBalancePaise,
      reconciledByUserId: adminId,
    );

    // Monthly Bank Reconciliation
    final bankCb = await (db.select(db.cashBankAccounts)
          ..where((a) => a.code.equals('BANK_MAIN')))
        .getSingle();
    final bankTx = await (db.select(db.cashBankTransactions)
          ..where((t) => t.cashBankAccountId.equals(bankCb.id)))
        .getSingle();
    await finOpsRepo.createBankReconciliation(
      cashBankAccountId: bankCb.id,
      periodMonth: '2026-11',
      statementDate: '2026-11-30',
      statementClosingBalancePaise: -50000,
      statementItems: [
        BankStatementItemInput(
          statementDate: '2026-11-05',
          description: 'NEFT Distillery Co',
          amountPaise: 50000,
          direction: 'WITHDRAWAL',
          matchedCashBankTransactionId: bankTx.id,
        ),
      ],
      reconciledByUserId: adminId,
    );

    // Financial Reports & Trial Balance check
    final tb = await finRepRepo.getTrialBalance();
    final totalDr = tb.fold<int>(0, (s, r) => s + r.totalDebitPaise);
    final totalCr = tb.fold<int>(0, (s, r) => s + r.totalCreditPaise);
    expect(totalDr, greaterThan(0));
    expect(totalDr, totalCr);

    final summary = await finRepRepo.getDashboardSummary();
    expect(summary.totalIncomePaise, greaterThan(0));
    expect(summary.totalExpensesPaise, 250000);
    expect(summary.onlineClearingBalancePaise, 60000);

    // Period Closing & Super Admin Reopening
    final novPeriod = await (db.select(db.financialPeriods)
          ..where((p) => p.periodMonth.equals('2026-11')))
        .getSingle();
    await acctRepo.closePeriod(
      periodId: novPeriod.id,
      actorUserId: adminId,
    );

    final cashCoa = await (db.select(db.chartOfAccounts)
          ..where((a) => a.accountCode.equals('1001')))
        .getSingle();
    final miscCoa = await (db.select(db.chartOfAccounts)
          ..where((a) => a.accountCode.equals('4004')))
        .getSingle();
    await expectLater(
      () => acctRepo.postJournal(
        entryDate: '2026-11-25',
        narration: 'Late posting',
        postedByUserId: adminId,
        lines: [
          JournalLineInput(accountId: cashCoa.id, debitPaise: 1000),
          JournalLineInput(accountId: miscCoa.id, creditPaise: 1000),
        ],
      ),
      throwsStateError,
    );

    await expectLater(
      () => acctRepo.reopenPeriod(
        periodId: novPeriod.id,
        superAdminUserId: adminId,
        reason: 'Need adjustment',
      ),
      throwsStateError,
    );
    await acctRepo.reopenPeriod(
      periodId: novPeriod.id,
      superAdminUserId: superAdminId,
      reason: 'Year-end audit adjustment',
    );
    await acctRepo.postJournal(
      entryDate: '2026-11-25',
      narration: 'Post after reopen',
      postedByUserId: superAdminId,
      lines: [
        JournalLineInput(accountId: cashCoa.id, debitPaise: 1000),
        JournalLineInput(accountId: miscCoa.id, creditPaise: 1000),
      ],
    );
  });
}
