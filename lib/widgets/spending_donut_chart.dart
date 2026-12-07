import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/formatters.dart';
import '../services/analytics_service.dart';

class SpendingDonutChart extends StatelessWidget {
  const SpendingDonutChart({
    super.key,
    required this.breakdown,
    required this.currencyCode,
    this.chartSize = 168,
    this.maxLegendItems = 5,
  });

  final List<CategoryBreakdown> breakdown;
  final String currencyCode;
  final double chartSize;
  final int maxLegendItems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = breakdown.fold(0.0, (sum, item) => sum + item.amount);

    if (breakdown.isEmpty || total <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            AppStrings.noExpensesRecorded,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final visibleLegend = breakdown.take(maxLegendItems).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 430;
        final donut = SizedBox(
          width: chartSize,
          height: chartSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(chartSize),
                painter: _DonutChartPainter(
                  breakdown: breakdown,
                  trackColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.totalSpent,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppFormatters.currency(
                          total,
                          currencyCode: currencyCode,
                          compact: true,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        final legend = Column(
          mainAxisSize: MainAxisSize.min,
          children: visibleLegend.map((item) {
            final pct = (item.percentage * 100).toStringAsFixed(0);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: item.category.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.category.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pct%',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppFormatters.currency(
                      item.amount,
                      currencyCode: currencyCode,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );

        if (isWide) {
          return Row(
            children: [
              donut,
              const SizedBox(width: 24),
              Expanded(child: legend),
            ],
          );
        }

        return Column(
          children: [
            donut,
            const SizedBox(height: 18),
            legend,
          ],
        );
      },
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({
    required this.breakdown,
    required this.trackColor,
  });

  final List<CategoryBreakdown> breakdown;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final strokeWidth = size.width * 0.14;
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    double startAngle = -math.pi / 2;
    final gap = breakdown.length > 1 ? 0.04 : 0.0;

    for (final segment in breakdown) {
      final sweepAngle =
          (segment.percentage * 2 * math.pi - gap).clamp(0.02, 2 * math.pi);

      final paint = Paint()
        ..color = segment.category.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += segment.percentage * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.breakdown != breakdown ||
        oldDelegate.trackColor != trackColor;
  }
}
