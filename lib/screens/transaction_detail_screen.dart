import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/navigation/app_routes.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/category_badge.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/no_internet_dialog.dart';

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  final String transactionId;

  Future<void> _confirmDelete(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.deleteTransaction),
        content: const Text(AppStrings.deleteTransactionConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      if (!await ensureInternetConnection(context)) return;
      if (!context.mounted) return;
      try {
        await context.read<ExpenseProvider>().deleteTransaction(id);
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      } catch (e) {
        debugPrint('Failed to delete transaction: $e');
        if (!context.mounted) return;
        AppFeedback.showError(context, AppStrings.errDeleteTransaction);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final tx = expenseProvider.findById(transactionId);

    if (tx == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.transactionTitle)),
        body: const EmptyStateView(
          icon: Icons.receipt_long_outlined,
          title: AppStrings.transactionNotFound,
          subtitle: AppStrings.transactionNotFoundSubtitle,
        ),
      );
    }

    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final amountColor = tx.isIncome ? fColors.income : fColors.expense;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.transactionDetails),
        actions: [
          IconButton(
            tooltip: AppStrings.editTooltip,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).pushNamed(
                AppRoutes.addEditTransaction,
                arguments: AddEditTransactionArgs(existingTransaction: tx),
              );
            },
          ),
          IconButton(
            tooltip: AppStrings.deleteTooltip,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context, tx.id),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: ResponsiveContentContainer(
            maxWidth: 600,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        CategoryBadge(
                          category: tx.category,
                          size: 64,
                          iconSize: 30,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tx.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppFormatters.currency(
                            tx.signedAmount,
                            currencyCode: currencyCode,
                            showPlusSign: true,
                          ),
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: amountColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Chip(
                          label: Text(
                            tx.isIncome ? AppStrings.income : AppStrings.expense,
                            style: TextStyle(
                              color: amountColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          backgroundColor: tx.isIncome
                              ? fColors.incomeContainer
                              : fColors.expenseContainer,
                          side: BorderSide.none,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        _DetailRow(
                          icon: Icons.category_outlined,
                          label: AppStrings.categoryLabel,
                          value: tx.category.label,
                        ),
                        const Divider(height: 24),
                        _DetailRow(
                          icon: Icons.calendar_today_outlined,
                          label: AppStrings.dateLabel,
                          value: AppFormatters.fullDateTime(tx.date),
                        ),
                        const Divider(height: 24),
                        _DetailRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: AppStrings.paymentMethodLabel,
                          value: tx.paymentMethod.label,
                        ),
                        if (tx.note.trim().isNotEmpty) ...[
                          const Divider(height: 24),
                          _DetailRow(
                            icon: Icons.notes_rounded,
                            label: AppStrings.notesLabel,
                            value: tx.note,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.addEditTransaction,
                      arguments: AddEditTransactionArgs(existingTransaction: tx),
                    );
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text(AppStrings.editTransaction),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
