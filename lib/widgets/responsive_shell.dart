import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/navigation/app_routes.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/responsive.dart';
import '../core/utils/workspace_refresh.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/network_provider.dart';
import '../providers/recurring_bill_provider.dart';
import '../screens/analytics_screen.dart';
import '../screens/auth_screen.dart';
import '../screens/budgets_screen.dart';
import '../screens/home_dashboard_screen.dart';
import '../screens/recurring_bills_screen.dart';
import '../screens/transactions_screen.dart';
import '../services/notification_service.dart';
import 'brand_logo.dart';
import 'empty_state_view.dart';
import 'no_internet_dialog.dart';

class ResponsiveShell extends StatelessWidget {
  const ResponsiveShell({super.key});

  static const List<String> _titles = [
    AppStrings.appName,
    AppStrings.titleTransactions,
    AppStrings.titleBudgets,
    AppStrings.titleBills,
    AppStrings.titleAnalytics,
  ];

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: AppStrings.navOverview,
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: AppStrings.navActivity,
    ),
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
      label: AppStrings.navBudgets,
    ),
    NavigationDestination(
      icon: Icon(Icons.event_repeat_outlined),
      selectedIcon: Icon(Icons.event_repeat_rounded),
      label: AppStrings.navBills,
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights_rounded),
      label: AppStrings.navAnalytics,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final billProvider = context.watch<RecurringBillProvider>();
    final authProvider = context.watch<AuthProvider>();
    final networkProvider = context.watch<NetworkProvider>();
    final isLoading = expenseProvider.isLoading;
    final errorMessage = expenseProvider.errorMessage;
    final selectedIndex = navProvider.selectedIndex;
    final screenClass = Responsive.of(context);
    final useRail = screenClass != ScreenSizeClass.compact;
    final extendedRail = screenClass == ScreenSizeClass.expanded;

    NotificationService.instance.setOnBillNotificationTap(
      () => navProvider.setIndex(3),
    );

    if (networkProvider.shouldAutoPromptOffline) {
      networkProvider.markOfflinePromptHandled();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          showNoInternetDialog(
            context,
            allowContinueOffline: true,
            onRestored: () => refreshWorkspace(context),
          );
        }
      });
    }

    final hasDueAutoBills = !billProvider.isLoading &&
        billProvider.bills.any((b) => b.autoTrack && b.isDueNow());
    if (hasDueAutoBills &&
        (!networkProvider.monitoringEnabled || networkProvider.isOnline)) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted) return;
        try {
          final recorded = await billProvider.processDueAutoBills(
            recordTransaction: expenseProvider.addTransaction,
          );
          if (recorded.isNotEmpty && context.mounted) {
            AppFeedback.showSuccess(
              context,
              'Auto-tracked ${recorded.length} recurring expense${recorded.length == 1 ? '' : 's'}',
            );
          }
        } catch (e) {
          debugPrint('Auto-track recurring bills skipped: $e');
        }
      });
    }

    const pages = <Widget>[
      HomeDashboardScreen(),
      TransactionsScreen(),
      BudgetsScreen(),
      RecurringBillsScreen(),
      AnalyticsScreen(),
    ];

    final fab = FloatingActionButton.extended(
      onPressed: () {
        Navigator.of(context).pushNamed(AppRoutes.addEditTransaction);
      },
      icon: const Icon(Icons.add_rounded),
      label: const Text(AppStrings.fabAdd),
    );

    final Widget mainContent;
    if (isLoading) {
      mainContent = const Center(child: CircularProgressIndicator());
    } else if (errorMessage != null) {
      mainContent = EmptyStateView(
        icon: Icons.cloud_off_rounded,
        title: AppStrings.unableToSyncTitle,
        subtitle: errorMessage,
        actionLabel: AppStrings.retrySync,
        onAction: () => refreshWorkspace(context),
      );
    } else {
      mainContent = IndexedStack(
        index: selectedIndex,
        children: pages,
      );
    }

    final body = Column(
      children: [
        OfflineStatusBanner(
          onRestored: () => refreshWorkspace(context),
        ),
        Expanded(child: mainContent),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (selectedIndex == 0) ...[
              const BudgetlyLogo(size: 32, showShadow: false),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                _titles[selectedIndex],
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (authProvider.isFirebaseEnabled)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: authProvider.isEmailSynced
                  ? Tooltip(
                      message: 'Synced with ${authProvider.email ?? 'Email'}',
                      child: IconButton(
                        icon: Icon(
                          Icons.cloud_done_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        onPressed: () {
                          Navigator.of(context).pushNamed(AppRoutes.settings);
                        },
                      ),
                    )
                  : TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushNamed(
                          AppRoutes.login,
                          arguments: const AuthScreenArgs(
                            initialMode: AuthScreenMode.syncWithEmail,
                            allowGuestContinue: false,
                          ),
                        );
                      },
                      icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                      label: const Text(AppStrings.syncEmail),
                    ),
            ),
          IconButton(
            tooltip: AppStrings.tooltipSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.settings);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: useRail
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: selectedIndex,
                    extended: extendedRail,
                    onDestinationSelected: navProvider.setIndex,
                    labelType: extendedRail
                        ? NavigationRailLabelType.none
                        : NavigationRailLabelType.all,
                    destinations: _destinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: d.icon,
                            selectedIcon: d.selectedIcon,
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
      bottomNavigationBar: useRail
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: navProvider.setIndex,
              destinations: _destinations,
            ),
      floatingActionButton: fab,
    );
  }
}
