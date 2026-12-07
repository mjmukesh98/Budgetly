import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/formatters.dart';
import '../core/utils/input_validators.dart';
import '../core/utils/responsive.dart';
import '../models/budget_model.dart';
import '../models/expense_category.dart';
import '../providers/budget_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/month_selector_bar.dart';
import '../widgets/no_internet_dialog.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _showBudgetDialog(
    BuildContext context, {
    BudgetModel? existing,
  }) async {
    final currencyCode = context.read<SettingsProvider>().currencyCode;
    final symbol = AppFormatters.symbolFor(currencyCode);

    final result = await showDialog<({ExpenseCategory category, double limit})>(
      context: context,
      builder: (context) => _BudgetFormDialog(
        existing: existing,
        currencySymbol: symbol,
      ),
    );

    if (result != null && context.mounted) {
      if (!await ensureInternetConnection(context)) return;
      if (!context.mounted) return;
      try {
        await context.read<BudgetProvider>().upsertBudget(
              category: result.category,
              monthlyLimit: result.limit,
            );
      } catch (e) {
        debugPrint('Failed to save budget: $e');
        if (!context.mounted) return;
        AppFeedback.showError(context, AppStrings.errSaveBudget);
      }
    }
  }

  Future<void> _removeBudget(BuildContext context, String id) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    try {
      await context.read<BudgetProvider>().removeBudget(id);
    } catch (e) {
      debugPrint('Failed to remove budget: $e');
      if (!context.mounted) return;
      AppFeedback.showError(context, AppStrings.errDeleteBudget);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final budgetProvider = context.watch<BudgetProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final currencyCode = settingsProvider.currencyCode;
    final theme = Theme.of(context);
    final fColors = context.financialColors;

    final progressItems = budgetProvider.progressForMonth(
      expenseProvider.allTransactions,
      expenseProvider.selectedMonth,
    );

    final totalLimit = budgetProvider.totalAllocatedBudget;
    final totalSpentInBudgets =
        progressItems.fold(0.0, (sum, item) => sum + item.spent);
    final overallRatio =
        totalLimit <= 0 ? 0.0 : (totalSpentInBudgets / totalLimit).clamp(0.0, 1.0);
    final columns = Responsive.gridColumns(context);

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
                FilledButton.tonalIcon(
                  onPressed: () => _showBudgetDialog(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(AppStrings.addCategoryBudget),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.monthlyBudgetUtilization,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(overallRatio * 100).round()}%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: totalSpentInBudgets > totalLimit
                                ? fColors.expense
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: overallRatio,
                        minHeight: 10,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          totalSpentInBudgets > totalLimit
                              ? fColors.expense
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Spent: ${AppFormatters.currency(totalSpentInBudgets, currencyCode: currencyCode)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Allocated: ${AppFormatters.currency(totalLimit, currencyCode: currencyCode)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (progressItems.isEmpty)
              EmptyStateView(
                icon: Icons.account_balance_wallet_outlined,
                title: AppStrings.noCategoryBudgets,
                subtitle: AppStrings.noCategoryBudgetsSubtitle,
                actionLabel: AppStrings.createFirstBudget,
                onAction: () => _showBudgetDialog(context),
              )
            else if (columns == 1)
              Column(
                children: progressItems
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: BudgetProgressCard(
                          progress: item,
                          currencyCode: currencyCode,
                          onEdit: () => _showBudgetDialog(
                            context,
                            existing: item.budget,
                          ),
                          onDelete: () =>
                              _removeBudget(context, item.budget.id),
                        ),
                      ),
                    )
                    .toList(),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 14.0;
                  final itemWidth =
                      (constraints.maxWidth - (spacing * (columns - 1))) /
                          columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: progressItems.map((item) {
                      return SizedBox(
                        width: itemWidth,
                        child: BudgetProgressCard(
                          progress: item,
                          currencyCode: currencyCode,
                          onEdit: () => _showBudgetDialog(
                            context,
                            existing: item.budget,
                          ),
                          onDelete: () =>
                              _removeBudget(context, item.budget.id),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetFormDialog extends StatefulWidget {
  const _BudgetFormDialog({
    required this.existing,
    required this.currencySymbol,
  });

  final BudgetModel? existing;
  final String currencySymbol;

  @override
  State<_BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<_BudgetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limitController;
  late ExpenseCategory _selectedCategory;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.monthlyLimit.toStringAsFixed(0)
          : '',
    );
    _selectedCategory = widget.existing?.category ?? ExpenseCategory.food;
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expenseCategories = ExpenseCategory.forType(TransactionType.expense);

    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.existing == null
            ? AppStrings.createBudget
            : AppStrings.editBudget,
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<ExpenseCategory>(
                initialValue: _selectedCategory,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: AppStrings.categoryLabel),
                items: expenseCategories.map((cat) {
                  return DropdownMenuItem(
                    value: cat,
                    child: Row(
                      children: [
                        Icon(cat.icon, size: 18, color: cat.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            cat.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: widget.existing != null
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _limitController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  DecimalTextInputFormatter(decimalRange: 2),
                ],
                decoration: InputDecoration(
                  labelText: AppStrings.monthlyLimitLabel,
                  prefixText: '${widget.currencySymbol} ',
                  hintText: AppStrings.monthlyLimitHint,
                ),
                validator: (val) => InputValidators.validateAmount(
                  val,
                  emptyMessage: AppStrings.errBudgetLimit,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final limit = double.parse(_limitController.text.trim());
              Navigator.of(context).pop(
                (category: _selectedCategory, limit: limit),
              );
            }
          },
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
