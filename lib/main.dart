import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/navigation/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/network_provider.dart';
import 'providers/recurring_bill_provider.dart';
import 'providers/settings_provider.dart';
import 'services/auth_service.dart';
import 'services/finance_repository.dart';
import 'services/firestore_finance_repository.dart';
import 'services/network_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.instance.initialize();

  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  } catch (e) {
    debugPrint('Firebase App Check activation skipped: $e');
  }

  final authService = AuthService();
  final repository = FirestoreFinanceRepository();

  runApp(
    LedgerFlowApp(
      repository: repository,
      authService: authService,
      notificationScheduler: NotificationService.instance,
      onProfileSync: (user, {displayName}) => repository.syncUserProfile(
        user,
        displayNameOverride: displayName,
      ),
      onAccountDelete: repository.deleteUserWorkspace,
      enableSplash: true,
    ),
  );
}

class LedgerFlowApp extends StatelessWidget {
  const LedgerFlowApp({
    super.key,
    required this.repository,
    this.authService,
    this.notificationScheduler,
    this.onProfileSync,
    this.onAccountDelete,
    this.networkService,
    this.enableNetworkMonitoring,
    this.enableSplash = false,
    this.initialRouteOverride,
    this.splashDuration = const Duration(milliseconds: 1500),
  });

  final FinanceRepository repository;
  final AuthService? authService;
  final BillNotificationScheduler? notificationScheduler;
  final AuthProfileSyncCallback? onProfileSync;
  final AuthAccountDeleteCallback? onAccountDelete;
  final NetworkService? networkService;
  final bool? enableNetworkMonitoring;
  final bool enableSplash;
  final String? initialRouteOverride;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    final initialRoute = initialRouteOverride ??
        (enableSplash ? AppRoutes.splash : AppRoutes.home);
    final monitorNetwork = enableNetworkMonitoring ?? (authService != null);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(
          create: (_) => NetworkProvider(
            networkService: networkService,
            monitoringEnabled: monitorNetwork,
          )..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            authService: authService,
            onProfileSync: onProfileSync,
            onAccountDelete: onAccountDelete,
          )..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(repository)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(repository)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => BudgetProvider(repository)..load(),
        ),
        ChangeNotifierProxyProvider<SettingsProvider, RecurringBillProvider>(
          create: (_) => RecurringBillProvider(
            repository,
            notificationScheduler: notificationScheduler,
          )..load(),
          update: (_, settings, billProvider) {
            final provider = billProvider ??
                (RecurringBillProvider(
                  repository,
                  notificationScheduler: notificationScheduler,
                )..load());
            provider.updateCurrencyCode(settings.currencyCode);
            return provider;
          },
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settings.themeMode,
            initialRoute: initialRoute,
            onGenerateInitialRoutes: (initialRouteName) => [
              AppRouter.onGenerateRoute(
                RouteSettings(name: initialRouteName),
                splashDuration: splashDuration,
              ),
            ],
            onGenerateRoute: (routeSettings) => AppRouter.onGenerateRoute(
              routeSettings,
              splashDuration: splashDuration,
            ),
          );
        },
      ),
    );
  }
}
