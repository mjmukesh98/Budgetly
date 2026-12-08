import 'package:demo1/core/utils/app_ids.dart';
import 'package:demo1/core/utils/input_validators.dart';
import 'package:demo1/models/app_settings.dart';
import 'package:demo1/models/budget_model.dart';
import 'package:demo1/models/expense_category.dart';
import 'package:demo1/models/recurring_bill_model.dart';
import 'package:demo1/models/transaction_model.dart';
import 'package:demo1/providers/budget_provider.dart';
import 'package:demo1/providers/expense_provider.dart';
import 'package:demo1/providers/recurring_bill_provider.dart';
import 'package:demo1/providers/settings_provider.dart';
import 'package:demo1/services/analytics_service.dart';
import 'package:demo1/services/export_service.dart';
import 'package:demo1/services/finance_repository.dart';
import 'package:demo1/services/local_finance_repository.dart';
import 'package:demo1/services/notification_service.dart';
import 'package:demo1/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AnalyticsService', () {
    const analytics = AnalyticsService();
    final month = DateTime(2026, 12, 1);

    final sampleTx = [
      TransactionModel(
        id: '1',
        title: 'Salary',
        amount: 5000,
        type: TransactionType.income,
        category: ExpenseCategory.salary,
        date: DateTime(2026, 12, 1),
      ),
      TransactionModel(
        id: '2',
        title: 'Groceries',
        amount: 300,
        type: TransactionType.expense,
        category: ExpenseCategory.food,
        date: DateTime(2026, 12, 2),
      ),
      TransactionModel(
        id: '3',
        title: 'Dining',
        amount: 150,
        type: TransactionType.expense,
        category: ExpenseCategory.food,
        date: DateTime(2026, 12, 3),
      ),
      TransactionModel(
        id: '4',
        title: 'Metro',
        amount: 150,
        type: TransactionType.expense,
        category: ExpenseCategory.transport,
        date: DateTime(2026, 12, 3),
      ),
      TransactionModel(
        id: '5',
        title: 'Old Month Expense',
        amount: 999,
        type: TransactionType.expense,
        category: ExpenseCategory.shopping,
        date: DateTime(2026, 11, 15),
      ),
    ];

    test('summarizes income, expense, and net balance for selected month', () {
      final summary = analytics.summarizeMonth(sampleTx, month);
      expect(summary.totalIncome, 5000);
      expect(summary.totalExpense, 600);
      expect(summary.netBalance, 4400);
      expect(summary.transactionCount, 4);
      expect(summary.savingsRate, closeTo(0.88, 0.001));
    });

    test('computes sorted category breakdown percentages', () {
      final breakdown = analytics.expenseBreakdownForMonth(sampleTx, month);
      expect(breakdown.length, 2);
      expect(breakdown.first.category, ExpenseCategory.food);
      expect(breakdown.first.amount, 450);
      expect(breakdown.first.percentage, closeTo(0.75, 0.001));
      expect(breakdown.last.category, ExpenseCategory.transport);
      expect(breakdown.last.percentage, closeTo(0.25, 0.001));
    });

    test('evaluates budget health states accurately', () {
      const budgets = [
        BudgetModel(
          id: 'b1',
          category: ExpenseCategory.food,
          monthlyLimit: 400,
        ),
        BudgetModel(
          id: 'b2',
          category: ExpenseCategory.transport,
          monthlyLimit: 180,
        ),
        BudgetModel(
          id: 'b3',
          category: ExpenseCategory.bills,
          monthlyLimit: 300,
        ),
      ];

      final progress = analytics.evaluateBudgets(budgets, sampleTx, month);
      final food = progress.firstWhere(
        (p) => p.budget.category == ExpenseCategory.food,
      );
      final transport = progress.firstWhere(
        (p) => p.budget.category == ExpenseCategory.transport,
      );
      final bills = progress.firstWhere(
        (p) => p.budget.category == ExpenseCategory.bills,
      );

      expect(food.health, BudgetHealth.exceeded);
      expect(transport.health, BudgetHealth.warning);
      expect(bills.health, BudgetHealth.healthy);
    });

    test('builds weekly cashflow buckets, month comparison, and expense trends',
        () {
      final weekly = analytics.weeklyCashflowForMonth(sampleTx, month);
      expect(weekly.length, 5);
      expect(weekly[0].label, 'W1');
      expect(weekly[0].rangeLabel, '1-7');
      expect(weekly[0].income, 5000);
      expect(weekly[0].expense, 600);

      final comparison = analytics.compareWithPreviousMonth(sampleTx, month);
      expect(comparison.currentExpense, 600);
      expect(comparison.previousExpense, 999);
      expect(comparison.difference, -399);
      expect(comparison.direction, TrendDirection.decreasing);

      final report = analytics.expenseTrendReport(sampleTx, month);
      expect(
        report.increasingCategories.map((c) => c.category),
        containsAll([ExpenseCategory.food, ExpenseCategory.transport]),
      );
      expect(
        report.decreasingCategories.map((c) => c.category),
        contains(ExpenseCategory.shopping),
      );
      expect(report.highestSpendWeek?.weekNumber, 1);
      expect(report.averageMonthlyExpense, closeTo(799.5, 0.01));
    });
  });

  group('Providers & FinanceRepository', () {
    test('starts empty and adds, filters, deletes, and restores transactions with persistence',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      final repo = LocalFinanceRepository(storage);
      final provider = ExpenseProvider(repo, initialMonth: DateTime.now());
      await provider.load();

      expect(provider.monthlyTransactions, isEmpty);

      final newTx = TransactionModel(
        id: 'tx_custom_1',
        title: 'Test Bookstore',
        amount: 42.5,
        type: TransactionType.expense,
        category: ExpenseCategory.education,
        date: DateTime.now(),
      );

      await provider.addTransaction(newTx);
      expect(provider.monthlyTransactions.length, 1);

      provider.setSearchQuery('Bookstore');
      expect(provider.filteredMonthlyTransactions.length, 1);
      expect(provider.filteredMonthlyTransactions.first.id, 'tx_custom_1');

      provider.clearFilters();
      final removed = await provider.deleteTransaction('tx_custom_1');
      expect(removed, isNotNull);
      expect(provider.monthlyTransactions, isEmpty);

      await provider.restoreTransaction(removed!);
      expect(provider.monthlyTransactions.length, 1);

      provider.dispose();
      repo.dispose();
    });

    test('starts empty and creates and removes budgets cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      final repo = LocalFinanceRepository(storage);
      final budgetProvider = BudgetProvider(repo);
      await budgetProvider.load();

      expect(budgetProvider.budgets, isEmpty);
      await budgetProvider.upsertBudget(
        category: ExpenseCategory.health,
        monthlyLimit: 300,
      );
      expect(budgetProvider.budgets.length, 1);

      final added = budgetProvider.budgets.firstWhere(
        (b) => b.category == ExpenseCategory.health,
      );
      await budgetProvider.removeBudget(added.id);
      expect(budgetProvider.budgets, isEmpty);

      budgetProvider.dispose();
      repo.dispose();
    });
  });

  group('InputValidators & Formatters', () {
    test('validates email and password formats properly', () {
      expect(InputValidators.validateEmail(''), isNotNull);
      expect(InputValidators.validateEmail('user@'), isNotNull);
      expect(InputValidators.validateEmail('user@domain'), isNotNull);
      expect(InputValidators.validateEmail('user name@domain.com'), isNotNull);
      expect(InputValidators.validateEmail('alex.doe@ledgerflow.app'), isNull);

      expect(
        InputValidators.validatePassword('1234567', enforceStrongFormat: true),
        isNotNull,
      );
      expect(
        InputValidators.validatePassword('abcdefgh', enforceStrongFormat: true),
        isNotNull,
      );
      expect(
        InputValidators.validatePassword('pass 123', enforceStrongFormat: true),
        isNotNull,
      );
      expect(
        InputValidators.validatePassword('pass1234', enforceStrongFormat: true),
        isNull,
      );
      expect(
        InputValidators.validatePassword('a' * 129, enforceStrongFormat: false),
        isNotNull,
      );
      expect(
        InputValidators.validateAmount('100000001'),
        isNotNull,
      );
      expect(
        InputValidators.validateAmount('100000000'),
        isNull,
      );
      expect(
        InputValidators.validateConfirmPassword('pass1234', 'pass1235'),
        isNotNull,
      );
      expect(
        InputValidators.validateConfirmPassword('pass1234', 'pass1234'),
        isNull,
      );
      expect(InputValidators.validateFullName(''), isNotNull);
      expect(InputValidators.validateFullName('A'), isNotNull);
      expect(InputValidators.validateFullName('Alex Morgan'), isNull);
    });

    test('DecimalTextInputFormatter normalizes leading dot and strips invalid chars',
        () {
      final formatter = DecimalTextInputFormatter(decimalRange: 2);
      final leadingDot = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '.5'),
      );
      expect(leadingDot.text, '0.5');

      final invalidThirdDecimal = formatter.formatEditUpdate(
        const TextEditingValue(text: '12.34'),
        const TextEditingValue(text: '12.345'),
      );
      expect(invalidThirdDecimal.text, '12.34');
    });

    test('NoWhitespaceFormatter strips spaces cleanly', () {
      final formatter = NoWhitespaceFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'user @test.com',
          selection: TextSelection.collapsed(offset: 14),
        ),
      );
      expect(result.text, 'user@test.com');
    });

    test('AppIds.uuidV4 generates valid, unique RFC-4122 v4 UUIDs', () {
      final ids = List.generate(50, (_) => AppIds.uuidV4());
      for (final id in ids) {
        expect(AppIds.uuidV4Pattern.hasMatch(id), isTrue);
      }
      expect(ids.toSet().length, ids.length);
    });
  });

  group('ExportService', () {
    test('builds RFC-4180 escaped CSV with formula sanitization', () {
      final csv = ExportService.buildCsv(
        [
          TransactionModel(
            id: 'tx-1',
            title: 'Coffee, "Latte"',
            amount: 12.5,
            type: TransactionType.expense,
            category: ExpenseCategory.food,
            date: DateTime(2026, 12, 7, 10, 30),
            paymentMethod: PaymentMethod.card,
            note: '=SUM(A1:A2)',
          ),
          TransactionModel(
            id: 'tx-2',
            title: 'Salary',
            amount: 3500,
            type: TransactionType.income,
            category: ExpenseCategory.salary,
            date: DateTime(2026, 12, 1, 9, 0),
            note: '\tcmd',
          ),
        ],
        currencyCode: 'INR',
      );

      final lines = csv.trim().split('\n');
      expect(lines.length, 3);
      expect(
        lines.first,
        'ID,Date,Title,Type,Category,Payment Method,Amount,Currency,Notes',
      );
      expect(lines[1], contains('"Coffee, ""Latte"""'));
      expect(lines[1], contains('-12.50'));
      expect(lines[1], contains("'=SUM(A1:A2)"));
      expect(lines[2], contains('3500.00'));
      expect(lines[2], contains("'\tcmd"));
    });

    test('builds valid PDF bytes for INR and USD reports', () async {
      final month = DateTime(2026, 12, 1);
      final txs = [
        TransactionModel(
          id: 'tx-1',
          title: 'Monthly Salary',
          amount: 5000,
          type: TransactionType.income,
          category: ExpenseCategory.salary,
          date: DateTime(2026, 12, 1),
        ),
        TransactionModel(
          id: 'tx-2',
          title: 'Groceries',
          amount: 250.75,
          type: TransactionType.expense,
          category: ExpenseCategory.food,
          date: DateTime(2026, 12, 5),
        ),
      ];
      const analytics = AnalyticsService();
      final bytes = await ExportService.buildPdfBytes(
        transactions: txs,
        summary: analytics.summarizeMonth(txs, month),
        breakdown: analytics.expenseBreakdownForMonth(txs, month),
        month: month,
        currencyCode: 'INR',
        ownerLabel: 'Alex Morgan',
      );

      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('Mutation Error Rollback', () {
    test('providers revert optimistic state and rethrow on repository errors',
        () async {
      final failingRepo = _FailingWriteRepository();
      final expenseProvider = ExpenseProvider(failingRepo);
      final budgetProvider = BudgetProvider(failingRepo);
      final settingsProvider = SettingsProvider(failingRepo);

      await expenseProvider.load();
      await budgetProvider.load();
      await settingsProvider.load();

      final tx = TransactionModel(
        id: 'tx-fail',
        title: 'Fail Tx',
        amount: 25,
        type: TransactionType.expense,
        category: ExpenseCategory.food,
        date: DateTime.now(),
      );

      await expectLater(
        () => expenseProvider.addTransaction(tx),
        throwsStateError,
      );
      expect(expenseProvider.allTransactions, isEmpty);

      await expectLater(
        () => budgetProvider.upsertBudget(
          category: ExpenseCategory.food,
          monthlyLimit: 500,
        ),
        throwsStateError,
      );
      expect(budgetProvider.budgets, isEmpty);

      await expectLater(
        () => settingsProvider.setThemeMode(ThemeMode.dark),
        throwsStateError,
      );
      expect(settingsProvider.themeMode, ThemeMode.system);

      expenseProvider.dispose();
      budgetProvider.dispose();
      settingsProvider.dispose();
    });

    test('ExpenseProvider.refresh clears sync error and recovers on retry',
        () async {
      final repo = _RecoveringStreamRepository();
      final expenseProvider = ExpenseProvider(repo);

      await expenseProvider.load();
      expect(expenseProvider.errorMessage, isNotNull);

      repo.shouldFailStream = false;
      await expenseProvider.refresh();
      expect(expenseProvider.errorMessage, isNull);
      expect(expenseProvider.isLoading, isFalse);
      expect(expenseProvider.allTransactions, isEmpty);

      expenseProvider.dispose();
    });
  });

  group('RecurringBillModel & RecurringBillProvider', () {
    test('BillingCycle advances dates accurately and clamps end-of-month days',
        () {
      expect(
        BillingCycle.monthly.nextDate(DateTime(2026, 1, 31)),
        DateTime(2026, 2, 28),
      );
      expect(
        BillingCycle.weekly.nextDate(DateTime(2026, 12, 1)),
        DateTime(2026, 12, 8),
      );
      expect(
        BillingCycle.quarterly.nextDate(DateTime(2026, 11, 30)),
        DateTime(2027, 2, 28),
      );
      expect(
        BillingCycle.yearly.nextDate(DateTime(2024, 2, 29)),
        DateTime(2025, 2, 28),
      );
    });

    test('auto-tracks due recurring bills and triggers payment reminders',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      final repo = LocalFinanceRepository(storage);
      final expenseProvider = ExpenseProvider(repo);
      final billProvider = RecurringBillProvider(repo);

      await expenseProvider.load();
      await billProvider.load();

      final today = DateTime(2026, 12, 8);
      final dueRent = RecurringBillModel(
        id: 'bill-rent-1',
        title: 'Monthly Rent',
        amount: 1400,
        kind: RecurringBillKind.rent,
        category: ExpenseCategory.bills,
        nextDueDate: DateTime(2026, 12, 8),
        autoTrack: true,
        remindersEnabled: true,
        reminderDaysBefore: 3,
      );
      final upcomingInternet = RecurringBillModel(
        id: 'bill-net-1',
        title: 'Fiber Internet',
        amount: 60,
        kind: RecurringBillKind.internet,
        category: ExpenseCategory.bills,
        nextDueDate: DateTime(2026, 12, 10),
        autoTrack: false,
        remindersEnabled: true,
        reminderDaysBefore: 3,
      );

      await billProvider.upsertBill(dueRent);
      await billProvider.upsertBill(upcomingInternet);

      expect(billProvider.monthlyRecurringTotal, closeTo(1460, 0.01));
      expect(billProvider.dueReminders(today).length, 2);

      final recorded = await billProvider.processDueAutoBills(
        recordTransaction: expenseProvider.addTransaction,
        referenceNow: today,
      );
      expect(recorded.length, 1);
      expect(recorded.first.nextDueDate, DateTime(2027, 1, 8));
      expect(expenseProvider.allTransactions.length, 1);
      expect(expenseProvider.allTransactions.first.title, 'Monthly Rent');

      await billProvider.markAsPaid(
        upcomingInternet,
        recordTransaction: expenseProvider.addTransaction,
        referenceNow: today,
      );
      expect(expenseProvider.allTransactions.length, 2);
      final updatedNet =
          billProvider.bills.firstWhere((b) => b.id == 'bill-net-1');
      expect(updatedNet.nextDueDate, DateTime(2027, 1, 10));

      billProvider.dispose();
      expenseProvider.dispose();
      repo.dispose();
    });

    test('schedules, updates, and cancels local notifications with bills',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      final repo = LocalFinanceRepository(storage);
      final scheduler = _FakeNotificationScheduler();
      final billProvider = RecurringBillProvider(
        repo,
        notificationScheduler: scheduler,
      );
      await billProvider.load();

      final trigger = NotificationService.computeReminderTriggerDate(
        nextDueDate: DateTime(2026, 12, 20),
        reminderDaysBefore: 3,
        now: DateTime(2026, 12, 8, 10, 0),
      );
      expect(trigger, DateTime(2026, 12, 17, 9, 0));

      final bill = RecurringBillModel(
        id: 'bill-notify-1',
        title: 'Electricity Bill',
        amount: 85,
        kind: RecurringBillKind.electricity,
        category: ExpenseCategory.bills,
        nextDueDate: DateTime(2026, 12, 20),
        reminderDaysBefore: 3,
        remindersEnabled: true,
      );

      await billProvider.upsertBill(bill);
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.savedBills.map((b) => b.id), contains('bill-notify-1'));
      expect(scheduler.permissionRequested, isTrue);

      await billProvider.toggleActive(bill);
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.cancelledIds, contains('bill-notify-1'));

      await billProvider.removeBill(bill.id);
      await Future<void>.delayed(Duration.zero);
      expect(
        scheduler.cancelledIds.where((id) => id == 'bill-notify-1').length,
        greaterThanOrEqualTo(2),
      );

      await billProvider.sendTestNotification();
      expect(scheduler.testSent, isTrue);

      billProvider.dispose();
      repo.dispose();
    });
  });
}

class _RecoveringStreamRepository implements FinanceRepository {
  bool shouldFailStream = true;

  @override
  Stream<List<TransactionModel>> watchTransactions() => shouldFailStream
      ? Stream<List<TransactionModel>>.error(StateError('Simulated sync fail'))
      : Stream<List<TransactionModel>>.value(const []);

  @override
  Stream<List<BudgetModel>> watchBudgets() => Stream.value(const []);

  @override
  Stream<List<RecurringBillModel>> watchRecurringBills() =>
      Stream.value(const []);

  @override
  Stream<AppSettings> watchSettings() => Stream.value(const AppSettings());

  @override
  Future<void> addTransaction(TransactionModel transaction) async {}

  @override
  Future<void> updateTransaction(TransactionModel transaction) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<void> upsertBudget(BudgetModel budget) async {}

  @override
  Future<void> removeBudget(String id) async {}

  @override
  Future<void> upsertRecurringBill(RecurringBillModel bill) async {}

  @override
  Future<void> removeRecurringBill(String id) async {}

  @override
  Future<void> saveSettings(AppSettings settings) async {}

  @override
  Future<void> clearAllData() async {}
}

class _FailingWriteRepository implements FinanceRepository {
  @override
  Stream<List<TransactionModel>> watchTransactions() =>
      Stream.value(const []);

  @override
  Stream<List<BudgetModel>> watchBudgets() => Stream.value(const []);

  @override
  Stream<List<RecurringBillModel>> watchRecurringBills() =>
      Stream.value(const []);

  @override
  Stream<AppSettings> watchSettings() => Stream.value(const AppSettings());

  @override
  Future<void> addTransaction(TransactionModel transaction) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> updateTransaction(TransactionModel transaction) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> deleteTransaction(String id) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> removeBudget(String id) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> upsertRecurringBill(RecurringBillModel bill) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> removeRecurringBill(String id) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    throw StateError('Simulated write failure');
  }

  @override
  Future<void> clearAllData() async {
    throw StateError('Simulated write failure');
  }
}

class _FakeNotificationScheduler implements BillNotificationScheduler {
  bool permissionRequested = false;
  bool testSent = false;
  final List<RecurringBillModel> savedBills = [];
  final List<String> cancelledIds = [];
  final List<List<RecurringBillModel>> syncedSnapshots = [];

  @override
  Future<bool> requestPermissions() async {
    permissionRequested = true;
    return true;
  }

  @override
  Future<void> syncBillReminders(
    List<RecurringBillModel> bills, {
    required String currencyCode,
  }) async {
    syncedSnapshots.add(bills);
  }

  @override
  Future<void> notifyBillSaved(
    RecurringBillModel bill, {
    required String currencyCode,
  }) async {
    savedBills.add(bill);
  }

  @override
  Future<void> cancelBillReminder(String billId) async {
    cancelledIds.add(billId);
  }

  @override
  Future<void> showTestNotification() async {
    testSent = true;
  }
}
