import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/formatters.dart';
import '../services/analytics_service.dart';

class BalanceHeroCard extends StatelessWidget {
  const BalanceHeroCard({
    super.key,
    required this.summary,
    required this.currencyCode,
    required this.month,
  });

  final MonthlySummary summary;
  final String currencyCode;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final savingsPct = (summary.savingsRate * 100).round();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.heroCardGradient,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Net Balance · ${AppFormatters.monthYear(month)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.pureWhite.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.pureWhite.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      savingsPct >= 0
                          ? Icons.savings_outlined
                          : Icons.trending_down_rounded,
                      size: 14,
                      color: AppColors.pureWhite,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Saved $savingsPct%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.pureWhite,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.currency(
                summary.netBalance,
                currencyCode: currencyCode,
              ),
              style: theme.textTheme.displaySmall?.copyWith(
                color: AppColors.pureWhite,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.pureWhite.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.pureWhite.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroFlowStat(
                    icon: Icons.arrow_downward_rounded,
                    iconBg: AppColors.heroIncomeIconBg,
                    label: AppStrings.income,
                    amount: AppFormatters.currency(
                      summary.totalIncome,
                      currencyCode: currencyCode,
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: AppColors.pureWhite.withValues(alpha: 0.2),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                Expanded(
                  child: _HeroFlowStat(
                    icon: Icons.arrow_upward_rounded,
                    iconBg: AppColors.heroExpenseIconBg,
                    label: AppStrings.expenses,
                    amount: AppFormatters.currency(
                      summary.totalExpense,
                      currencyCode: currencyCode,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroFlowStat extends StatelessWidget {
  const _HeroFlowStat({
    required this.icon,
    required this.iconBg,
    required this.label,
    required this.amount,
  });

  final IconData icon;
  final Color iconBg;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBg.withValues(alpha: 0.24),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 17, color: AppColors.pureWhite),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.pureWhite.withValues(alpha: 0.78),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: const TextStyle(
                    color: AppColors.pureWhite,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
