import 'package:demo1/core/navigation/app_routes.dart';
import 'package:demo1/main.dart';
import 'package:demo1/models/app_settings.dart';
import 'package:demo1/models/budget_model.dart';
import 'package:demo1/models/recurring_bill_model.dart';
import 'package:demo1/models/transaction_model.dart';
import 'package:demo1/services/finance_repository.dart';
import 'package:demo1/services/local_finance_repository.dart';
import 'package:demo1/services/network_service.dart';
import 'package:demo1/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Phone layout shows NavigationBar and switches tabs',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Budgetly'), findsOneWidget);
    expect(find.text('Recent Transactions'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Transactions'), findsOneWidget);

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Budget Utilization'), findsOneWidget);

    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    expect(find.text('6-Month Cashflow Trend'), findsOneWidget);
  });

  testWidgets('Tablet layout adapts to NavigationRail without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Spending Breakdown'), findsOneWidget);
    expect(find.text('Budget Watchlist'), findsOneWidget);
  });

  testWidgets('User can add a new expense transaction via form',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('New Transaction'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '75.50',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Fresh Market Lunch',
    );

    final saveBtn = find.text('Save Transaction');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Fresh Market Lunch'), findsOneWidget);
  });

  testWidgets('Create Budget dialog opens and saves without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Category Budget'));
    await tester.pumpAndSettle();

    expect(find.text('Create Budget'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly Limit'),
      '750',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Create Budget'), findsNothing);
    expect(find.textContaining('750'), findsWidgets);
  });

  testWidgets('Splash screen displays branding and transitions cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      LedgerFlowApp(
        repository: repo,
        enableSplash: true,
        splashDuration: const Duration(milliseconds: 50),
      ),
    );
    await tester.pump();

    expect(find.text('Budgetly'), findsOneWidget);
    expect(find.text('Smart Expense & Cloud Budget Tracker'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('Recent Transactions'), findsOneWidget);
  });

  testWidgets('Login & Sync with Email screen validates format on phone & tablet',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      LedgerFlowApp(
        repository: repo,
        initialRouteOverride: AppRoutes.login,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Cloud Account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('8+ chars'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name'),
      'A',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email Address'),
      'invalid-email',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'abc',
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Name must be at least 2 characters'),
      findsOneWidget,
    );
    expect(
      find.text('Enter a valid email (e.g. name@example.com)'),
      findsOneWidget,
    );
    expect(
      find.text('Password must be at least 8 characters'),
      findsOneWidget,
    );
  });

  testWidgets('Login screen renders two-pane layout on tablet without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      LedgerFlowApp(
        repository: repo,
        initialRouteOverride: AppRoutes.login,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Email Cloud Sync'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('All themes configure visible focused and focusedError borders',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      LedgerFlowApp(
        repository: repo,
        initialRouteOverride: AppRoutes.login,
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(TextFormField).first);
    final inputTheme = Theme.of(context).inputDecorationTheme;

    expect(inputTheme.border, isA<OutlineInputBorder>());
    expect(inputTheme.enabledBorder, isA<OutlineInputBorder>());
    expect(inputTheme.disabledBorder, isA<OutlineInputBorder>());
    expect(inputTheme.focusedBorder, isA<OutlineInputBorder>());
    expect(inputTheme.errorBorder, isA<OutlineInputBorder>());
    expect(inputTheme.focusedErrorBorder, isA<OutlineInputBorder>());
    expect(
      (inputTheme.focusedBorder! as OutlineInputBorder).borderSide.width,
      2.0,
    );
    expect(
      (inputTheme.focusedErrorBorder! as OutlineInputBorder).borderSide.width,
      2.0,
    );

    await tester.tap(find.widgetWithText(TextFormField, 'Email Address'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('Pull-to-refresh reloads workspace data smoothly on main screen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);

    await tester.fling(
      find.textContaining('Net Balance'),
      const Offset(0, 320),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent Transactions'), findsOneWidget);
  });

  testWidgets('Analytics shows Export CSV & PDF buttons and validates empty export',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();

    expect(find.text('Export CSV'), findsOneWidget);
    expect(find.text('Export PDF'), findsOneWidget);

    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(
      find.text('Add at least one transaction before exporting.'),
      findsOneWidget,
    );
  });

  testWidgets('Settings exposes Export & Reports options',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Export & Reports'), findsOneWidget);
    expect(find.text('Export All Transactions (CSV)'), findsOneWidget);
    expect(find.text('Export Monthly Report (PDF)'), findsOneWidget);
  });

  testWidgets('Budget mutation failure shows error SnackBar instead of silent failure',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FailingBudgetRepo();
    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Category Budget'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly Limit'),
      '400',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not save budget'), findsOneWidget);
  });

  testWidgets('Offline mode shows No Internet dialog, banner, and recovers on Retry',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var isOnline = false;
    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      LedgerFlowApp(
        repository: repo,
        enableNetworkMonitoring: true,
        networkService: NetworkService(checker: () async => isOnline),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No Internet Connection'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.text('Continue Offline'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(
      find.text('Still offline. Please check your Wi-Fi or mobile data.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Continue Offline'));
    await tester.pumpAndSettle();

    expect(find.text('No Internet Connection'), findsNothing);
    expect(find.text('No internet connection · Offline mode'), findsOneWidget);

    isOnline = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('No internet connection · Offline mode'), findsNothing);
    expect(find.text('Back online! Syncing your data...'), findsOneWidget);
  });

  testWidgets('Action requiring internet prompts No Internet dialog when offline',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      LedgerFlowApp(
        repository: repo,
        enableNetworkMonitoring: true,
        networkService: NetworkService(checker: () async => false),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue Offline'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Category Budget'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly Limit'),
      '500',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('No Internet Connection'), findsOneWidget);
    expect(
      find.text(
        'This action requires an active internet connection. Please connect to Wi-Fi or mobile data and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Analytics shows Weekly/Monthly toggle, Comparison, Trends, and Statement sheet',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();

    expect(find.text('Monthly Expense Comparison'), findsOneWidget);
    expect(find.text('Expense Trends'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);

    final weeklyBtn = find.text('Weekly');
    await tester.ensureVisible(weeklyBtn);
    await tester.pumpAndSettle();
    await tester.tap(weeklyBtn);
    await tester.pumpAndSettle();
    expect(find.textContaining('Weekly Breakdown'), findsOneWidget);

    final statementBtn = find.text('Statement');
    await tester.ensureVisible(statementBtn);
    await tester.pumpAndSettle();
    await tester.tap(statementBtn);
    await tester.pumpAndSettle();
    expect(find.text('Monthly Expense Statement'), findsOneWidget);
    expect(find.text('Category-Wise Report'), findsWidgets);
  });

  testWidgets(
      'Bills tab allows adding Monthly Rent preset, displays reminder, and marks paid',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = await StorageService.create();
    final repo = LocalFinanceRepository(storage);
    addTearDown(repo.dispose);

    await tester.pumpWidget(LedgerFlowApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Recurring Total'), findsOneWidget);

    await tester.tap(find.text('+ Monthly Rent'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '1200',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Rent'), findsOneWidget);
    expect(find.textContaining('Payment Reminders'), findsOneWidget);

    await tester.tap(find.text('Mark Paid').first);
    await tester.pumpAndSettle();

    expect(find.text('Bill marked as paid & expense recorded'), findsOneWidget);
    expect(find.text('Test Alert'), findsOneWidget);
  });
}

class _FailingBudgetRepo implements FinanceRepository {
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
  Future<void> addTransaction(TransactionModel transaction) async {}

  @override
  Future<void> updateTransaction(TransactionModel transaction) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    throw StateError('Permission denied');
  }

  @override
  Future<void> removeBudget(String id) async {
    throw StateError('Permission denied');
  }

  @override
  Future<void> upsertRecurringBill(RecurringBillModel bill) async {}

  @override
  Future<void> removeRecurringBill(String id) async {}

  @override
  Future<void> saveSettings(AppSettings settings) async {}

  @override
  Future<void> clearAllData() async {}
}
