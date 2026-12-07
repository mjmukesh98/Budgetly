import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/navigation/app_routes.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/filter_chip_bar.dart';
import '../widgets/month_selector_bar.dart';
import '../widgets/no_internet_dialog.dart';
import '../widgets/transaction_tile.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<ExpenseProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final items = expenseProvider.filteredMonthlyTransactions;
    final theme = Theme.of(context);

    final hasActiveFilters = expenseProvider.searchQuery.isNotEmpty ||
        expenseProvider.filterType != TransactionFilterType.all ||
        expenseProvider.selectedCategoryFilter != null;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ResponsiveContentContainer(
            padding: EdgeInsets.fromLTRB(
              Responsive.horizontalPadding(context),
              12,
              Responsive.horizontalPadding(context),
              12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MonthSelectorBar(
                      selectedMonth: expenseProvider.selectedMonth,
                      onPrevious: expenseProvider.previousMonth,
                      onNext: expenseProvider.nextMonth,
                      onResetToCurrent: () =>
                          expenseProvider.setSelectedMonth(DateTime.now()),
                    ),
                    if (hasActiveFilters)
                      TextButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          expenseProvider.clearFilters();
                        },
                        icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                        label: const Text(AppStrings.clearFilters),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: expenseProvider.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: AppStrings.searchTransactionsHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: expenseProvider.searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              expenseProvider.setSearchQuery('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                FilterChipBar(
                  selectedType: expenseProvider.filterType,
                  selectedCategory: expenseProvider.selectedCategoryFilter,
                  onTypeChanged: expenseProvider.setFilterType,
                  onCategoryChanged: expenseProvider.setCategoryFilter,
                ),
                const SizedBox(height: 12),
                Text(
                  '${items.length} transaction${items.length == 1 ? '' : 's'} in ${AppFormatters.monthYear(expenseProvider.selectedMonth)}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStateView(
              icon: Icons.receipt_long_rounded,
              title: hasActiveFilters
                  ? AppStrings.noMatchingTransactions
                  : AppStrings.noTransactionsThisMonth,
              subtitle: hasActiveFilters
                  ? AppStrings.adjustSearchSubtitle
                  : AppStrings.tapPlusToAddSubtitle,
              actionLabel: hasActiveFilters ? null : AppStrings.addTransaction,
              onAction: hasActiveFilters
                  ? null
                  : () {
                      Navigator.of(context)
                          .pushNamed(AppRoutes.addEditTransaction);
                    },
            ),
          )
        else
          SliverToBoxAdapter(
            child: ResponsiveContentContainer(
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(context),
                4,
                Responsive.horizontalPadding(context),
                96,
              ),
              child: Card(
                child: Column(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      TransactionTile(
                        transaction: items[i],
                        currencyCode: currencyCode,
                        showDivider: i < items.length - 1,
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.transactionDetail,
                            arguments: TransactionDetailArgs(
                              transactionId: items[i].id,
                            ),
                          );
                        },
                        confirmDismiss: () =>
                            ensureInternetConnection(context),
                        onDismissed: () async {
                          final deleted = items[i];
                          try {
                            await expenseProvider.deleteTransaction(deleted.id);
                          } catch (e) {
                            debugPrint('Failed to delete transaction: $e');
                            if (!context.mounted) return;
                            AppFeedback.showError(
                              context,
                              AppStrings.errDeleteTransaction,
                            );
                            return;
                          }
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('Deleted "${deleted.title}"'),
                                action: SnackBarAction(
                                  label: AppStrings.undo,
                                  onPressed: () async {
                                    if (!await ensureInternetConnection(
                                      context,
                                    )) {
                                      return;
                                    }
                                    try {
                                      await expenseProvider
                                          .restoreTransaction(deleted);
                                    } catch (e) {
                                      debugPrint(
                                          'Failed to restore transaction: $e');
                                      if (!context.mounted) return;
                                      AppFeedback.showError(
                                        context,
                                        AppStrings.errRestoreTransaction,
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
