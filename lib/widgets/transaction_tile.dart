import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import 'category_badge.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.currencyCode,
    required this.onTap,
    this.confirmDismiss,
    this.onDismissed,
    this.showDivider = false,
  });

  final TransactionModel transaction;
  final String currencyCode;
  final VoidCallback onTap;
  final Future<bool> Function()? confirmDismiss;
  final VoidCallback? onDismissed;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final amountColor =
        transaction.isIncome ? fColors.income : theme.colorScheme.onSurface;

    final tileContent = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryBadge(category: transaction.category),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${transaction.category.label} · ${transaction.paymentMethod.label} · ${AppFormatters.friendlyDate(transaction.date)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              AppFormatters.currency(
                transaction.signedAmount,
                currencyCode: currencyCode,
                showPlusSign: true,
              ),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );

    final widgetWithDivider = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        tileContent,
        if (showDivider)
          Divider(
            height: 1,
            indent: 72,
            endIndent: 14,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
          ),
      ],
    );

    if (onDismissed == null) {
      return widgetWithDivider;
    }

    return Dismissible(
      key: ValueKey('dismiss_${transaction.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: confirmDismiss == null ? null : (_) => confirmDismiss!(),
      onDismissed: (_) => onDismissed?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: fColors.expenseContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: fColors.expense,
        ),
      ),
      child: widgetWithDivider,
    );
  }
}
