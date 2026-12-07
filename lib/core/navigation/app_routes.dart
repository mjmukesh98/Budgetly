import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense_category.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../screens/add_edit_transaction_screen.dart';
import '../../screens/auth_screen.dart';
import '../../screens/settings_screen.dart';
import '../../screens/splash_screen.dart';
import '../../screens/transaction_detail_screen.dart';
import '../../widgets/responsive_shell.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String home = '/home';
  static const String addEditTransaction = '/transaction/edit';
  static const String transactionDetail = '/transaction/detail';
  static const String settings = '/settings';
}

class AddEditTransactionArgs {
  const AddEditTransactionArgs({
    this.existingTransaction,
    this.initialType,
  });

  final TransactionModel? existingTransaction;
  final TransactionType? initialType;
}

class TransactionDetailArgs {
  const TransactionDetailArgs({required this.transactionId});

  final String transactionId;
}

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(
    RouteSettings routeSettings, {
    Duration splashDuration = const Duration(milliseconds: 1500),
  }) {
    switch (routeSettings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => SplashScreen(minimumDuration: splashDuration),
        );
      case AppRoutes.login:
        final args = routeSettings.arguments as AuthScreenArgs?;
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          builder: (_) => AuthScreen(
            initialMode: args?.initialMode ?? AuthScreenMode.signIn,
            allowGuestContinue: args?.allowGuestContinue ?? true,
          ),
        );
      case AppRoutes.home:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const _AuthRouteGuard(child: ResponsiveShell()),
        );
      case AppRoutes.addEditTransaction:
        final args = routeSettings.arguments as AddEditTransactionArgs?;
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          fullscreenDialog: true,
          builder: (_) => _AuthRouteGuard(
            child: AddEditTransactionScreen(
              existingTransaction: args?.existingTransaction,
              initialType: args?.initialType,
            ),
          ),
        );
      case AppRoutes.transactionDetail:
        final args = routeSettings.arguments as TransactionDetailArgs;
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => _AuthRouteGuard(
            child: TransactionDetailScreen(
              transactionId: args.transactionId,
            ),
          ),
        );
      case AppRoutes.settings:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const _AuthRouteGuard(child: SettingsScreen()),
        );
      default:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const _AuthRouteGuard(child: ResponsiveShell()),
        );
    }
  }
}

class _AuthRouteGuard extends StatelessWidget {
  const _AuthRouteGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isFirebaseEnabled) {
      return child;
    }
    if (!auth.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!auth.shouldEnterHome) {
      return const AuthScreen();
    }
    return child;
  }
}
