import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/expense_category.dart';
import '../providers/expense_provider.dart';

class FilterChipBar extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.selectedType,
    required this.selectedCategory,
    required this.onTypeChanged,
    required this.onCategoryChanged,
  });

  final TransactionFilterType selectedType;
  final ExpenseCategory? selectedCategory;
  final ValueChanged<TransactionFilterType> onTypeChanged;
  final ValueChanged<ExpenseCategory?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _TypeChip(
            label: AppStrings.all,
            selected: selectedType == TransactionFilterType.all,
            onTap: () => onTypeChanged(TransactionFilterType.all),
          ),
          const SizedBox(width: 8),
          _TypeChip(
            label: AppStrings.expenses,
            selected: selectedType == TransactionFilterType.expense,
            onTap: () => onTypeChanged(TransactionFilterType.expense),
          ),
          const SizedBox(width: 8),
          _TypeChip(
            label: AppStrings.income,
            selected: selectedType == TransactionFilterType.income,
            onTap: () => onTypeChanged(TransactionFilterType.income),
          ),
          const SizedBox(width: 12),
          Container(
            width: 1,
            height: 24,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          const SizedBox(width: 12),
          ...ExpenseCategory.values.map((category) {
            final isSelected = selectedCategory == category;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                selected: isSelected,
                avatar: Icon(
                  category.icon,
                  size: 16,
                  color: isSelected ? null : category.color,
                ),
                label: Text(category.label),
                onSelected: (_) => onCategoryChanged(category),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
