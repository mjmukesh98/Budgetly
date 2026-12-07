import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/budget_model.dart';
import 'category_badge.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.progress,
    required this.currencyCode,
    this.onEdit,
    this.onDelete,
  });

  final BudgetProgress progress;
  final String currencyCode;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final budget = progress.budget;

    final Color statusColor;
    final Color statusBg;
    final String statusLabel;

    switch (progress.health) {
      case BudgetHealth.exceeded:
        statusColor = fColors.expense;
        statusBg = fColors.expenseContainer;
        statusLabel = AppStrings.overBudget;
      case BudgetHealth.warning:
        statusColor = fColors.warning;
        statusBg = fColors.warningContainer;
        statusLabel = AppStrings.nearLimit;
      case BudgetHealth.healthy:
        statusColor = fColors.income;
        statusBg = fColors.incomeContainer;
        statusLabel = AppStrings.onTrack;
    }

    final pct = (progress.ratio * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryBadge(category: budget.category, size: 42, iconSize: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.category.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        progress.remaining >= 0
                            ? '${AppFormatters.currency(progress.remaining, currencyCode: currencyCode)} left'
                            : '${AppFormatters.currency(progress.remaining.abs(), currencyCode: currencyCode)} over',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: progress.remaining >= 0
                              ? theme.colorScheme.onSurfaceVariant
                              : fColors.expense,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onEdit != null || onDelete != null)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    onSelected: (value) {
                      if (value == 'edit') onEdit?.call();
                      if (value == 'delete') onDelete?.call();
                    },
                    itemBuilder: (context) => [
                      if (onEdit != null)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text(AppStrings.editLimit),
                        ),
                      if (onDelete != null)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(AppStrings.removeBudget),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress.clampedRatio,
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${AppFormatters.currency(progress.spent, currencyCode: currencyCode)} spent',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '$pct% of ${AppFormatters.currency(budget.monthlyLimit, currencyCode: currencyCode)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
