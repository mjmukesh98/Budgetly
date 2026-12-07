import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/budget_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/network_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/no_internet_dialog.dart';

/// Reloads transactions, budgets, and settings streams for pull-to-refresh.
Future<void> refreshWorkspace(BuildContext context) async {
  final network = context.read<NetworkProvider>();
  final expenseProvider = context.read<ExpenseProvider>();
  final budgetProvider = context.read<BudgetProvider>();
  final settingsProvider = context.read<SettingsProvider>();

  if (network.monitoringEnabled) {
    final online = await network.checkNow();
    if (!context.mounted) return;
    if (!online) {
      await showNoInternetDialog(
        context,
        allowContinueOffline: true,
        onRestored: () => refreshWorkspace(context),
      );
      return;
    }
  }

  await Future.wait([
    expenseProvider.refresh(),
    budgetProvider.refresh(),
    settingsProvider.refresh(),
  ]);
}
