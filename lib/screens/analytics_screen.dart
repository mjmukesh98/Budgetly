import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../services/analytics_service.dart';
import '../services/export_service.dart';
import '../widgets/cashflow_bar_chart.dart';
import '../widgets/category_badge.dart';
import '../widgets/metric_stat_card.dart';
import '../widgets/month_selector_bar.dart';
import '../widgets/spending_donut_chart.dart';

enum AnalyticsChartPeriod { monthly, weekly }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, this.exportService});

  final ExportService? exportService;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isExporting = false;
  AnalyticsChartPeriod _chartPeriod = AnalyticsChartPeriod.monthly;

  ExportService get _exportService => widget.exportService ?? ExportService();

  Future<void> _exportCsv() async {
    if (_isExporting) return;
    final expenseProvider = context.read<ExpenseProvider>();
    final currencyCode = context.read<SettingsProvider>().currencyCode;
    final monthlyTx = expenseProvider.monthlyTransactions;

    if (monthlyTx.isEmpty) {
      AppFeedback.showError(context, AppStrings.exportNothingToExport);
      return;
    }

    setState(() => _isExporting = true);
    try {
      await _exportService.exportTransactionsCsv(
        transactions: monthlyTx,
        currencyCode: currencyCode,
        month: expenseProvider.selectedMonth,
      );
      if (mounted) {
        AppFeedback.showSuccess(context, AppStrings.exportCsvSuccess);
      }
    } catch (e) {
      debugPrint('CSV export failed: $e');
      if (mounted) {
        AppFeedback.showError(context, AppStrings.exportFailedPrefix);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportPdf() async {
    if (_isExporting) return;
    final expenseProvider = context.read<ExpenseProvider>();
    final currencyCode = context.read<SettingsProvider>().currencyCode;
    final auth = context.read<AuthProvider>();
    final monthlyTx = expenseProvider.monthlyTransactions;

    if (monthlyTx.isEmpty) {
      AppFeedback.showError(context, AppStrings.exportNothingToExport);
      return;
    }

    final ownerLabel = auth.displayName?.trim().isNotEmpty == true
        ? auth.displayName!.trim()
        : auth.email;

    setState(() => _isExporting = true);
    try {
      await _exportService.exportMonthlyPdf(
        transactions: monthlyTx,
        summary: expenseProvider.currentMonthSummary,
        breakdown: expenseProvider.currentMonthBreakdown,
        month: expenseProvider.selectedMonth,
        currencyCode: currencyCode,
        ownerLabel: ownerLabel,
      );
      if (mounted) {
        AppFeedback.showSuccess(context, AppStrings.exportPdfSuccess);
      }
    } catch (e) {
      debugPrint('PDF export failed: $e');
      if (mounted) {
        AppFeedback.showError(context, AppStrings.exportFailedPrefix);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _openMonthlyStatement() {
    final expenseProvider = context.read<ExpenseProvider>();
    final currencyCode = context.read<SettingsProvider>().currencyCode;
    final auth = context.read<AuthProvider>();
    final summary = expenseProvider.currentMonthSummary;
    final breakdown = expenseProvider.currentMonthBreakdown;
    final comparison = expenseProvider.monthlyExpenseComparison;
    final monthlyTx = expenseProvider.monthlyTransactions;
    final selectedMonth = expenseProvider.selectedMonth;
    final ownerLabel = auth.displayName?.trim().isNotEmpty == true
        ? auth.displayName!.trim()
        : auth.email;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colorScheme = theme.colorScheme;
        final fColors = sheetContext.financialColors;
        final savingsPct = (summary.savingsRate * 100).round();

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return SafeArea(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.monthlyExpenseStatement,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${AppFormatters.monthYear(selectedMonth)}${ownerLabel != null && ownerLabel.isNotEmpty ? ' · $ownerLabel' : ''}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: AppStrings.exportPdf,
                        onPressed: monthlyTx.isEmpty
                            ? null
                            : () {
                                Navigator.of(sheetContext).pop();
                                _exportPdf();
                              },
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: colorScheme.surfaceContainerLow,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _StatementRow(
                            label: AppStrings.totalIncome,
                            value: AppFormatters.currency(
                              summary.totalIncome,
                              currencyCode: currencyCode,
                            ),
                            valueColor: fColors.income,
                          ),
                          const SizedBox(height: 8),
                          _StatementRow(
                            label: AppStrings.totalExpenses,
                            value: AppFormatters.currency(
                              summary.totalExpense,
                              currencyCode: currencyCode,
                            ),
                            valueColor: fColors.expense,
                          ),
                          const Divider(height: 20),
                          _StatementRow(
                            label: 'Net Savings ($savingsPct%)',
                            value: AppFormatters.currency(
                              summary.netBalance,
                              currencyCode: currencyCode,
                              showPlusSign: true,
                            ),
                            valueColor: summary.netBalance >= 0
                                ? fColors.income
                                : fColors.expense,
                            isBold: true,
                          ),
                          const SizedBox(height: 6),
                          _StatementRow(
                            label:
                                'vs ${AppFormatters.shortMonth(comparison.previousMonth)} Expenses',
                            value: _formatComparisonDelta(
                              comparison,
                              currencyCode,
                            ),
                            valueColor: _comparisonColor(comparison, fColors),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppStrings.categoryWiseReport,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (breakdown.isEmpty)
                    Text(
                      AppStrings.noExpensesRecorded,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    ...breakdown.map((item) {
                      final pct = (item.percentage * 100).toStringAsFixed(1);
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CategoryBadge(
                          category: item.category,
                          size: 32,
                          iconSize: 16,
                        ),
                        title: Text(
                          item.category.label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${item.count} item${item.count == 1 ? '' : 's'} · $pct%',
                        ),
                        trailing: Text(
                          AppFormatters.currency(
                            item.amount,
                            currencyCode: currencyCode,
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  Text(
                    '${AppStrings.titleTransactions} (${monthlyTx.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (monthlyTx.isEmpty)
                    Text(
                      AppStrings.noTransactionsThisMonth,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    ...monthlyTx.map((tx) {
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tx.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${AppFormatters.friendlyDate(tx.date)} · ${tx.category.label} · ${tx.paymentMethod.label}',
                        ),
                        trailing: Text(
                          AppFormatters.currency(
                            tx.signedAmount,
                            currencyCode: currencyCode,
                            showPlusSign: true,
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tx.isIncome ? fColors.income : fColors.expense,
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: monthlyTx.isEmpty
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
                                  _exportCsv();
                                },
                          icon: const Icon(Icons.table_chart_outlined, size: 18),
                          label: const Text(AppStrings.exportCsv),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: monthlyTx.isEmpty
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
                                  _exportPdf();
                                },
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 18,
                          ),
                          label: const Text(AppStrings.exportPdf),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  static String _formatComparisonDelta(
    MonthlyExpenseComparison comparison,
    String currencyCode,
  ) {
    if (comparison.currentExpense == 0 && comparison.previousExpense == 0) {
      return 'No spending yet';
    }
    final diffText = AppFormatters.currency(
      comparison.difference,
      currencyCode: currencyCode,
      showPlusSign: true,
    );
    final pct = comparison.percentageChange;
    if (pct == null) return '$diffText (New)';
    final pctVal = (pct * 100).toStringAsFixed(1);
    final pctPrefix = pct > 0 ? '+' : '';
    return '$diffText ($pctPrefix$pctVal%)';
  }

  static Color _comparisonColor(
    MonthlyExpenseComparison comparison,
    FinancialColors fColors,
  ) {
    switch (comparison.direction) {
      case TrendDirection.increasing:
        return fColors.expense;
      case TrendDirection.decreasing:
        return fColors.income;
      case TrendDirection.stable:
        return fColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final summary = expenseProvider.currentMonthSummary;
    final breakdown = expenseProvider.currentMonthBreakdown;
    final cashflow = expenseProvider.cashflowTrend;
    final weeklyCashflow = expenseProvider.weeklyCashflow;
    final comparison = expenseProvider.monthlyExpenseComparison;
    final trendReport = expenseProvider.expenseTrendReport;
    final categoryTrendsByCat = {
      for (final t in expenseProvider.categoryTrends) t.category: t,
    };
    final isWide = Responsive.isMediumOrLarger(context);
    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final savingsPct = (summary.savingsRate * 100).round();

    final metricsSection = LayoutBuilder(
      builder: (context, constraints) {
        final colCount = constraints.maxWidth >= 680
            ? 3
            : (constraints.maxWidth >= 360 ? 2 : 1);

        final cards = [
          MetricStatCard(
            label: AppStrings.totalIncome,
            value: AppFormatters.currency(
              summary.totalIncome,
              currencyCode: currencyCode,
            ),
            icon: Icons.south_west_rounded,
            accentColor: fColors.income,
            subtitle:
                'Prev ${AppFormatters.currency(comparison.previousIncome, currencyCode: currencyCode, compact: true)}',
          ),
          MetricStatCard(
            label: AppStrings.totalExpenses,
            value: AppFormatters.currency(
              summary.totalExpense,
              currencyCode: currencyCode,
            ),
            icon: Icons.north_east_rounded,
            accentColor: fColors.expense,
            subtitle:
                'Avg ${AppFormatters.currency(expenseProvider.averageDailyExpense, currencyCode: currencyCode)}/day',
          ),
          MetricStatCard(
            label: AppStrings.savingsRate,
            value: '$savingsPct%',
            icon: Icons.savings_rounded,
            accentColor: theme.colorScheme.primary,
            subtitle:
                'Saved ${AppFormatters.currency(summary.netBalance, currencyCode: currencyCode)}',
          ),
        ];

        if (colCount == 1) {
          return Column(
            children: [
              cards[0],
              const SizedBox(height: 12),
              cards[1],
              const SizedBox(height: 12),
              cards[2],
            ],
          );
        }

        const spacing = 12.0;
        final width = (constraints.maxWidth - spacing * (colCount - 1)) / colCount;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((c) => SizedBox(width: width, child: c))
              .toList(),
        );
      },
    );

    final donutCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.expenseDistribution,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            SpendingDonutChart(
              breakdown: breakdown,
              currencyCode: currencyCode,
              chartSize: 175,
              maxLegendItems: 8,
            ),
          ],
        ),
      ),
    );

    final cashflowCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _chartPeriod == AnalyticsChartPeriod.monthly
                      ? AppStrings.sixMonthCashflowTrend
                      : '${AppStrings.weeklyExpenseBreakdown} · ${AppFormatters.shortMonth(expenseProvider.selectedMonth)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SegmentedButton<AnalyticsChartPeriod>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: AnalyticsChartPeriod.weekly,
                      label: Text(AppStrings.weeklyLabel),
                    ),
                    ButtonSegment(
                      value: AnalyticsChartPeriod.monthly,
                      label: Text(AppStrings.monthlyLabel),
                    ),
                  ],
                  selected: {_chartPeriod},
                  onSelectionChanged: (selection) {
                    setState(() => _chartPeriod = selection.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_chartPeriod == AnalyticsChartPeriod.monthly)
              CashflowBarChart(
                points: cashflow,
                currencyCode: currencyCode,
              )
            else
              WeeklyCashflowChart(
                points: weeklyCashflow,
                currencyCode: currencyCode,
              ),
          ],
        ),
      ),
    );

    final comparisonCard = _MonthlyComparisonCard(
      comparison: comparison,
      currencyCode: currencyCode,
    );

    final trendsCard = _ExpenseTrendsCard(
      report: trendReport,
      currencyCode: currencyCode,
    );

    final categoryTableCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.categoryRanking,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  AppStrings.categoryWiseReport,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (breakdown.isEmpty)
              Text(
                'No expense categories to rank for ${AppFormatters.monthYear(expenseProvider.selectedMonth)}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...breakdown.map((item) {
                final pct = (item.percentage * 100).toStringAsFixed(1);
                final trend = categoryTrendsByCat[item.category];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CategoryBadge(
                            category: item.category,
                            size: 38,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        item.category.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (trend != null &&
                                        trend.direction !=
                                            TrendDirection.stable) ...[
                                      const SizedBox(width: 8),
                                      _TrendPill(trend: trend),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${item.count} transaction${item.count == 1 ? '' : 's'} · $pct%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            AppFormatters.currency(
                              item.amount,
                              currencyCode: currencyCode,
                            ),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: item.percentage.clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            item.category.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 96),
      child: ResponsiveContentContainer(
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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _openMonthlyStatement,
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: const Text(AppStrings.viewStatement),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isExporting ? null : _exportCsv,
                      icon: const Icon(Icons.table_chart_outlined, size: 18),
                      label: const Text(AppStrings.exportCsv),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _isExporting ? null : _exportPdf,
                      icon: _isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.picture_as_pdf_outlined,
                              size: 18,
                            ),
                      label: const Text(AppStrings.exportPdf),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            metricsSection,
            const SizedBox(height: 16),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: donutCard),
                  const SizedBox(width: 16),
                  Expanded(child: cashflowCard),
                ],
              )
            else ...[
              donutCard,
              const SizedBox(height: 16),
              cashflowCard,
            ],
            const SizedBox(height: 16),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: comparisonCard),
                  const SizedBox(width: 16),
                  Expanded(child: trendsCard),
                ],
              )
            else ...[
              comparisonCard,
              const SizedBox(height: 16),
              trendsCard,
            ],
            const SizedBox(height: 16),
            categoryTableCard,
          ],
        ),
      ),
    );
  }
}

class _MonthlyComparisonCard extends StatelessWidget {
  const _MonthlyComparisonCard({
    required this.comparison,
    required this.currencyCode,
  });

  final MonthlyExpenseComparison comparison;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fColors = context.financialColors;
    final maxExpense =
        math.max(comparison.currentExpense, comparison.previousExpense);
    final currentRatio =
        maxExpense > 0 ? (comparison.currentExpense / maxExpense) : 0.0;
    final previousRatio =
        maxExpense > 0 ? (comparison.previousExpense / maxExpense) : 0.0;

    final Color badgeColor;
    final IconData badgeIcon;
    final String badgeText;

    if (comparison.currentExpense == 0 && comparison.previousExpense == 0) {
      badgeColor = colorScheme.onSurfaceVariant;
      badgeIcon = Icons.horizontal_rule_rounded;
      badgeText = 'No expense history';
    } else if (comparison.direction == TrendDirection.increasing) {
      badgeColor = fColors.expense;
      badgeIcon = Icons.trending_up_rounded;
      final pct = comparison.percentageChange;
      badgeText = pct == null
          ? '+${AppFormatters.currency(comparison.difference, currencyCode: currencyCode)} vs ${AppFormatters.shortMonth(comparison.previousMonth)}'
          : '+${(pct * 100).toStringAsFixed(1)}% vs ${AppFormatters.shortMonth(comparison.previousMonth)}';
    } else if (comparison.direction == TrendDirection.decreasing) {
      badgeColor = fColors.income;
      badgeIcon = Icons.trending_down_rounded;
      final pct = comparison.percentageChange ?? 0;
      badgeText =
          '${(pct * 100).toStringAsFixed(1)}% vs ${AppFormatters.shortMonth(comparison.previousMonth)}';
    } else {
      badgeColor = fColors.warning;
      badgeIcon = Icons.trending_flat_rounded;
      badgeText =
          'Steady vs ${AppFormatters.shortMonth(comparison.previousMonth)}';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.monthlyExpenseComparison,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, size: 15, color: badgeColor),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            badgeText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ComparisonBarRow(
              label: AppFormatters.monthYear(comparison.currentMonth),
              amount: AppFormatters.currency(
                comparison.currentExpense,
                currencyCode: currencyCode,
              ),
              ratio: currentRatio,
              color: fColors.expense,
            ),
            const SizedBox(height: 12),
            _ComparisonBarRow(
              label: AppFormatters.monthYear(comparison.previousMonth),
              amount: AppFormatters.currency(
                comparison.previousExpense,
                currencyCode: currencyCode,
              ),
              ratio: previousRatio,
              color: colorScheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 14),
            Text(
              'Net difference: ${AppFormatters.currency(comparison.difference, currencyCode: currencyCode, showPlusSign: true)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonBarRow extends StatelessWidget {
  const _ComparisonBarRow({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.color,
  });

  final String label;
  final String amount;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              amount,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _ExpenseTrendsCard extends StatelessWidget {
  const _ExpenseTrendsCard({
    required this.report,
    required this.currencyCode,
  });

  final ExpenseTrendReport report;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fColors = context.financialColors;
    final hasAnyTrends = report.increasingCategories.isNotEmpty ||
        report.decreasingCategories.isNotEmpty ||
        report.highestSpendWeek != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.expenseTrends,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (!hasAnyTrends)
              Text(
                AppStrings.noExpensesRecorded,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (report.highestSpendWeek != null)
                    Chip(
                      avatar: Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: Text(
                        'Peak ${report.highestSpendWeek!.label} (${report.highestSpendWeek!.rangeLabel}): ${AppFormatters.currency(report.highestSpendWeek!.expense, currencyCode: currencyCode, compact: true)}',
                      ),
                    ),
                  if (report.averageMonthlyExpense > 0)
                    Chip(
                      avatar: Icon(
                        Icons.show_chart_rounded,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: Text(
                        '6M Avg: ${AppFormatters.currency(report.averageMonthlyExpense, currencyCode: currencyCode, compact: true)}/mo',
                      ),
                    ),
                ],
              ),
              if (report.increasingCategories.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  AppStrings.increasingExpenses,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fColors.expense,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                ...report.increasingCategories.take(3).map(
                      (trend) => _TrendCategoryRow(
                        trend: trend,
                        currencyCode: currencyCode,
                      ),
                    ),
              ],
              if (report.decreasingCategories.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  AppStrings.decreasingExpenses,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fColors.income,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                ...report.decreasingCategories.take(3).map(
                      (trend) => _TrendCategoryRow(
                        trend: trend,
                        currencyCode: currencyCode,
                      ),
                    ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TrendCategoryRow extends StatelessWidget {
  const _TrendCategoryRow({
    required this.trend,
    required this.currencyCode,
  });

  final CategoryTrend trend;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final isUp = trend.direction == TrendDirection.increasing;
    final color = isUp ? fColors.expense : fColors.income;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              trend.category.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            AppFormatters.currency(
              trend.difference,
              currencyCode: currencyCode,
              showPlusSign: true,
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendPill extends StatelessWidget {
  const _TrendPill({required this.trend});

  final CategoryTrend trend;

  @override
  Widget build(BuildContext context) {
    final fColors = context.financialColors;
    final isUp = trend.direction == TrendDirection.increasing;
    final color = isUp ? fColors.expense : fColors.income;
    final pct = trend.percentageChange;
    final text = pct == null
        ? 'New'
        : '${pct > 0 ? '+' : ''}${(pct * 100).round()}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
      ),
    );
  }
}

class _StatementRow extends StatelessWidget {
  const _StatementRow({
    required this.label,
    required this.value,
    required this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
