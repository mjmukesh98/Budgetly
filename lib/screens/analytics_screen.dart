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
import '../services/export_service.dart';
import '../widgets/cashflow_bar_chart.dart';
import '../widgets/category_badge.dart';
import '../widgets/metric_stat_card.dart';
import '../widgets/month_selector_bar.dart';
import '../widgets/spending_donut_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, this.exportService});

  final ExportService? exportService;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isExporting = false;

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

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final summary = expenseProvider.currentMonthSummary;
    final breakdown = expenseProvider.currentMonthBreakdown;
    final cashflow = expenseProvider.cashflowTrend;
    final isWide = Responsive.isMediumOrLarger(context);
    final theme = Theme.of(context);
    final fColors = context.financialColors;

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
          ),
          MetricStatCard(
            label: AppStrings.totalExpenses,
            value: AppFormatters.currency(
              summary.totalExpense,
              currencyCode: currencyCode,
            ),
            icon: Icons.north_east_rounded,
            accentColor: fColors.expense,
          ),
          MetricStatCard(
            label: AppStrings.savingsRate,
            value: '${(summary.savingsRate * 100).round()}%',
            icon: Icons.savings_rounded,
            accentColor: theme.colorScheme.primary,
            subtitle:
                'Avg ${AppFormatters.currency(expenseProvider.averageDailyExpense, currencyCode: currencyCode)}/day',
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
            Text(
              AppStrings.sixMonthCashflowTrend,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            CashflowBarChart(
              points: cashflow,
              currencyCode: currencyCode,
            ),
          ],
        ),
      ),
    );

    final categoryTableCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.categoryRanking,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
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
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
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
                            Text(
                              item.category.label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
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
                          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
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
            categoryTableCard,
          ],
        ),
      ),
    );
  }
}
