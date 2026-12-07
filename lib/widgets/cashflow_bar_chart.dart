import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../services/analytics_service.dart';

class CashflowBarChart extends StatelessWidget {
  const CashflowBarChart({
    super.key,
    required this.points,
    required this.currencyCode,
  });

  final List<MonthlyCashflowPoint> points;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fColors = context.financialColors;

    final maxVal = points.fold<double>(0.0, (prev, p) {
      return math.max(prev, math.max(p.income, p.expense));
    });

    if (points.isEmpty || maxVal <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            AppStrings.noTrendsData,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _LegendItem(color: fColors.income, label: AppStrings.income),
            const SizedBox(width: 16),
            _LegendItem(color: fColors.expense, label: AppStrings.expense),
            const Spacer(),
            Text(
              'Peak ${AppFormatters.currency(maxVal, currencyCode: currencyCode, compact: true)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 170,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: points.map((point) {
              final incomeFactor = (point.income / maxVal).clamp(0.0, 1.0);
              final expenseFactor = (point.expense / maxVal).clamp(0.0, 1.0);

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _BarColumn(
                              factor: incomeFactor,
                              color: fColors.income,
                            ),
                            const SizedBox(width: 4),
                            _BarColumn(
                              factor: expenseFactor,
                              color: fColors.expense,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppFormatters.shortMonth(point.month),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.factor,
    required this.color,
  });

  final double factor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final height = math.max(6.0, factor * 136.0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      width: 12,
      height: factor == 0 ? 4 : height,
      decoration: BoxDecoration(
        color: factor == 0 ? color.withValues(alpha: 0.2) : color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
