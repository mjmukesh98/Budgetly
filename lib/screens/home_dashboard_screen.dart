import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/navigation/app_routes.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../core/utils/workspace_refresh.dart';
import '../models/expense_category.dart';
import '../providers/auth_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/recurring_bill_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/balance_hero_card.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/metric_stat_card.dart';
import '../widgets/month_selector_bar.dart';
import '../widgets/spending_donut_chart.dart';
import '../widgets/transaction_tile.dart';
import 'auth_screen.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final budgetProvider = context.watch<BudgetProvider>();
    final billProvider = context.watch<RecurringBillProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final navProvider = context.read<NavigationProvider>();
    final dueReminders = billProvider.dueReminders();

    final currencyCode = settingsProvider.currencyCode;
    final summary = expenseProvider.currentMonthSummary;
    final breakdown = expenseProvider.currentMonthBreakdown;
    final recentTransactions = expenseProvider.monthlyTransactions.take(5).toList();
    final budgetProgress = budgetProvider.progressForMonth(
      expenseProvider.allTransactions,
      expenseProvider.selectedMonth,
    );
    final isWide = Responsive.isMediumOrLarger(context);
    final fColors = context.financialColors;
    final theme = Theme.of(context);

    final topCategory = breakdown.isNotEmpty
        ? breakdown.first.category.label
        : AppStrings.noneYet;

    final quickStatsRow = LayoutBuilder(
      builder: (context, constraints) {
        final twoCols = constraints.maxWidth >= 340;
        final cards = [
          MetricStatCard(
            label: AppStrings.dailyAvgSpend,
            value: AppFormatters.currency(
              expenseProvider.averageDailyExpense,
              currencyCode: currencyCode,
            ),
            icon: Icons.speed_rounded,
            accentColor: theme.colorScheme.primary,
            subtitle:
                '${summary.transactionCount} ${AppStrings.entriesThisMonthSuffix}',
          ),
          MetricStatCard(
            label: AppStrings.topCategory,
            value: topCategory,
            icon: Icons.pie_chart_rounded,
            accentColor: fColors.warning,
            subtitle: breakdown.isNotEmpty
                ? AppFormatters.currency(
                    breakdown.first.amount,
                    currencyCode: currencyCode,
                  )
                : AppStrings.noExpensesYet,
          ),
        ];

        if (!twoCols) {
          return Column(
            children: [
              cards[0],
              const SizedBox(height: 12),
              cards[1],
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        );
      },
    );

    final quickActionsCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.addEditTransaction,
                    arguments: const AddEditTransactionArgs(
                      initialType: TransactionType.expense,
                    ),
                  );
                },
                icon: const Icon(Icons.remove_circle_outline_rounded),
                label: const Text(AppStrings.logExpense),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.addEditTransaction,
                    arguments: const AddEditTransactionArgs(
                      initialType: TransactionType.income,
                    ),
                  );
                },
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text(AppStrings.logIncome),
              ),
            ),
          ],
        ),
      ),
    );

    final spendingCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.spendingBreakdown,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => navProvider.setIndex(4),
                  child: const Text(AppStrings.titleAnalytics),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SpendingDonutChart(
              breakdown: breakdown,
              currencyCode: currencyCode,
              chartSize: 150,
              maxLegendItems: 4,
            ),
          ],
        ),
      ),
    );

    final budgetsPreviewCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.budgetWatchlist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => navProvider.setIndex(2),
                  child: const Text(AppStrings.manage),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (budgetProgress.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  AppStrings.noBudgetsConfigured,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              ...budgetProgress.take(2).map(
                    (bp) => Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: BudgetProgressCard(
                        progress: bp,
                        currencyCode: currencyCode,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );

    final recentSection = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.recentTransactions,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => navProvider.setIndex(1),
                  child: const Text(AppStrings.seeAll),
                ),
              ],
            ),
            if (recentTransactions.isEmpty)
              const EmptyStateView(
                icon: Icons.account_balance_wallet_outlined,
                title: AppStrings.noActivityTitle,
                subtitle: AppStrings.noActivitySubtitle,
              )
            else
              ...List.generate(recentTransactions.length, (i) {
                final tx = recentTransactions[i];
                return TransactionTile(
                  transaction: tx,
                  currencyCode: currencyCode,
                  showDivider: i < recentTransactions.length - 1,
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.transactionDetail,
                      arguments: TransactionDetailArgs(transactionId: tx.id),
                    );
                  },
                );
              }),
          ],
        ),
      ),
    );

    final Widget? syncBanner =
        (authProvider.isFirebaseEnabled && authProvider.isAnonymous)
            ? Card(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_sync_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.syncBannerTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              AppStrings.syncBannerSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.login,
                            arguments: const AuthScreenArgs(
                              initialMode: AuthScreenMode.syncWithEmail,
                              allowGuestContinue: false,
                            ),
                          );
                        },
                        child: const Text(AppStrings.syncBannerAction),
                      ),
                    ],
                  ),
                ),
              )
            : null;

    return RefreshIndicator(
      color: theme.colorScheme.primary,
      onRefresh: () => refreshWorkspace(context),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 12, bottom: 96),
        child: ResponsiveContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MonthSelectorBar(
              selectedMonth: expenseProvider.selectedMonth,
              onPrevious: expenseProvider.previousMonth,
              onNext: expenseProvider.nextMonth,
              onResetToCurrent: () =>
                  expenseProvider.setSelectedMonth(DateTime.now()),
            ),
            if (syncBanner != null) ...[
              const SizedBox(height: 12),
              syncBanner,
            ],
            if (dueReminders.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                color: fColors.warningContainer.withValues(alpha: 0.7),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: fColors.warning,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${AppStrings.upcomingRemindersTitle} (${dueReminders.length})',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Next: ${dueReminders.first.title} · ${AppFormatters.currency(dueReminders.first.amount, currencyCode: currencyCode)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () => navProvider.setIndex(3),
                        child: const Text(AppStrings.manage),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        BalanceHeroCard(
                          summary: summary,
                          currencyCode: currencyCode,
                          month: expenseProvider.selectedMonth,
                        ),
                        const SizedBox(height: 16),
                        quickStatsRow,
                        const SizedBox(height: 16),
                        quickActionsCard,
                        const SizedBox(height: 16),
                        budgetsPreviewCard,
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        spendingCard,
                        const SizedBox(height: 16),
                        recentSection,
                      ],
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  BalanceHeroCard(
                    summary: summary,
                    currencyCode: currencyCode,
                    month: expenseProvider.selectedMonth,
                  ),
                  const SizedBox(height: 14),
                  quickStatsRow,
                  const SizedBox(height: 14),
                  quickActionsCard,
                  const SizedBox(height: 14),
                  spendingCard,
                  const SizedBox(height: 14),
                  budgetsPreviewCard,
                  const SizedBox(height: 14),
                  recentSection,
                ],
              ),
          ],
        ),
      ),
      ),
    );
  }
}
