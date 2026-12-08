import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/app_ids.dart';
import '../core/utils/formatters.dart';
import '../core/utils/input_validators.dart';
import '../core/utils/responsive.dart';
import '../models/expense_category.dart';
import '../models/recurring_bill_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../providers/recurring_bill_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/no_internet_dialog.dart';

class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  RecurringBillFilter _filter = RecurringBillFilter.all;

  Future<void> _showBillDialog(
    BuildContext context, {
    RecurringBillModel? existing,
    RecurringBillKind? presetKind,
    String? presetTitle,
  }) async {
    final currencyCode = context.read<SettingsProvider>().currencyCode;
    final symbol = AppFormatters.symbolFor(currencyCode);

    final result = await showDialog<RecurringBillModel>(
      context: context,
      builder: (_) => _RecurringBillFormDialog(
        existing: existing,
        presetKind: presetKind,
        presetTitle: presetTitle,
        currencySymbol: symbol,
      ),
    );

    if (result == null || !context.mounted) return;
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;

    try {
      await context.read<RecurringBillProvider>().upsertBill(result);
      if (context.mounted) {
        AppFeedback.showSuccess(context, AppStrings.billSaved);
      }
    } catch (e) {
      debugPrint('Failed to save recurring bill: $e');
      if (context.mounted) {
        AppFeedback.showError(context, AppStrings.errSaveBill);
      }
    }
  }

  Future<void> _markPaid(BuildContext context, RecurringBillModel bill) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;

    final expenseProvider = context.read<ExpenseProvider>();
    final billProvider = context.read<RecurringBillProvider>();
    try {
      await billProvider.markAsPaid(
        bill,
        recordTransaction: expenseProvider.addTransaction,
      );
      if (context.mounted) {
        AppFeedback.showSuccess(context, AppStrings.billMarkedPaid);
      }
    } catch (e) {
      debugPrint('Failed to mark bill paid: $e');
      if (context.mounted) {
        AppFeedback.showError(context, AppStrings.errPayBill);
      }
    }
  }

  Future<void> _toggleActive(
    BuildContext context,
    RecurringBillModel bill,
  ) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;

    try {
      await context.read<RecurringBillProvider>().toggleActive(bill);
    } catch (e) {
      debugPrint('Failed to toggle recurring bill: $e');
      if (context.mounted) {
        AppFeedback.showError(context, AppStrings.errSaveBill);
      }
    }
  }

  Future<void> _deleteBill(BuildContext context, String id) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;

    try {
      await context.read<RecurringBillProvider>().removeBill(id);
      if (context.mounted) {
        AppFeedback.showSuccess(context, AppStrings.billDeleted);
      }
    } catch (e) {
      debugPrint('Failed to remove recurring bill: $e');
      if (context.mounted) {
        AppFeedback.showError(context, AppStrings.errDeleteBill);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final billProvider = context.watch<RecurringBillProvider>();
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fColors = context.financialColors;

    final reminders = billProvider.dueReminders();
    final filteredBills = billProvider.filteredBills(_filter);
    final monthlyTotal = billProvider.monthlyRecurringTotal;
    final columns = Responsive.gridColumns(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 96),
      child: ResponsiveContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.recurringMonthlyTotal,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppFormatters.currency(
                                monthlyTotal,
                                currencyCode: currencyCode,
                              ),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                await context
                                    .read<RecurringBillProvider>()
                                    .sendTestNotification();
                                if (context.mounted) {
                                  AppFeedback.showSuccess(
                                    context,
                                    AppStrings.testNotificationSent,
                                  );
                                }
                              },
                              icon: const Icon(
                                Icons.notifications_outlined,
                                size: 18,
                              ),
                              label: const Text(AppStrings.testAlert),
                            ),
                            FilledButton.icon(
                              onPressed: () => _showBillDialog(context),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text(AppStrings.addRecurringBill),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.quickAddPresets,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PresetChip(
                          kind: RecurringBillKind.rent,
                          onTap: () => _showBillDialog(
                            context,
                            presetKind: RecurringBillKind.rent,
                            presetTitle: AppStrings.billKindRent,
                          ),
                        ),
                        _PresetChip(
                          kind: RecurringBillKind.electricity,
                          onTap: () => _showBillDialog(
                            context,
                            presetKind: RecurringBillKind.electricity,
                            presetTitle: AppStrings.billKindElectricity,
                          ),
                        ),
                        _PresetChip(
                          kind: RecurringBillKind.internet,
                          onTap: () => _showBillDialog(
                            context,
                            presetKind: RecurringBillKind.internet,
                            presetTitle: AppStrings.billKindInternet,
                          ),
                        ),
                        _PresetChip(
                          kind: RecurringBillKind.subscription,
                          onTap: () => _showBillDialog(
                            context,
                            presetKind: RecurringBillKind.subscription,
                            presetTitle: 'Streaming Plan',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (reminders.isNotEmpty) ...[
              const SizedBox(height: 14),
              Card(
                color: fColors.warningContainer.withValues(alpha: 0.7),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active_rounded,
                            color: fColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${AppStrings.upcomingRemindersTitle} (${reminders.length})',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...reminders.take(3).map((bill) {
                        final dueText = _dueCountdownLabel(bill);
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${bill.title} · $dueText',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppFormatters.currency(
                                  bill.amount,
                                  currencyCode: currencyCode,
                                ),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                onPressed: () => _markPaid(context, bill),
                                child: const Text(AppStrings.markAsPaid),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterPill(
                    label: AppStrings.all,
                    selected: _filter == RecurringBillFilter.all,
                    onTap: () =>
                        setState(() => _filter = RecurringBillFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: AppStrings.rentAndBillsFilter,
                    selected: _filter == RecurringBillFilter.rentAndBills,
                    onTap: () => setState(
                      () => _filter = RecurringBillFilter.rentAndBills,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: AppStrings.subscriptionsFilter,
                    selected: _filter == RecurringBillFilter.subscriptions,
                    onTap: () => setState(
                      () => _filter = RecurringBillFilter.subscriptions,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: AppStrings.billKindRecurring,
                    selected: _filter == RecurringBillFilter.recurring,
                    onTap: () =>
                        setState(() => _filter = RecurringBillFilter.recurring),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: '${AppStrings.dueSoonFilter} (${reminders.length})',
                    selected: _filter == RecurringBillFilter.dueSoon,
                    onTap: () =>
                        setState(() => _filter = RecurringBillFilter.dueSoon),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (billProvider.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filteredBills.isEmpty)
              EmptyStateView(
                icon: Icons.event_repeat_rounded,
                title: AppStrings.noBillsConfigured,
                subtitle: AppStrings.noBillsSubtitle,
                actionLabel: AppStrings.addRecurringBill,
                onAction: () => _showBillDialog(context),
              )
            else if (columns == 1)
              Column(
                children: filteredBills
                    .map(
                      (bill) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RecurringBillCard(
                          bill: bill,
                          currencyCode: currencyCode,
                          dueLabel: _dueCountdownLabel(bill),
                          onMarkPaid: () => _markPaid(context, bill),
                          onEdit: () =>
                              _showBillDialog(context, existing: bill),
                          onToggleActive: () => _toggleActive(context, bill),
                          onDelete: () => _deleteBill(context, bill.id),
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
                    children: filteredBills.map((bill) {
                      return SizedBox(
                        width: itemWidth,
                        child: _RecurringBillCard(
                          bill: bill,
                          currencyCode: currencyCode,
                          dueLabel: _dueCountdownLabel(bill),
                          onMarkPaid: () => _markPaid(context, bill),
                          onEdit: () =>
                              _showBillDialog(context, existing: bill),
                          onToggleActive: () => _toggleActive(context, bill),
                          onDelete: () => _deleteBill(context, bill.id),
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

  static String _dueCountdownLabel(RecurringBillModel bill) {
    if (!bill.isActive) return 'Paused';
    final days = bill.daysUntilDue();
    if (days < 0) {
      final overdueDays = -days;
      return 'Overdue by $overdueDays day${overdueDays == 1 ? '' : 's'}';
    }
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    if (days <= 7) return 'Due in $days days';
    return 'Next: ${DateFormat('MMM d').format(bill.nextDueDate)}';
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.kind, required this.onTap});

  final RecurringBillKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(kind.icon, size: 17, color: kind.color),
      label: Text('+ ${kind.label}'),
      onPressed: onTap,
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: selected,
      label: Text(label),
      onSelected: (_) => onTap(),
    );
  }
}

class _RecurringBillCard extends StatelessWidget {
  const _RecurringBillCard({
    required this.bill,
    required this.currencyCode,
    required this.dueLabel,
    required this.onMarkPaid,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  final RecurringBillModel bill;
  final String currencyCode;
  final String dueLabel;
  final VoidCallback onMarkPaid;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fColors = context.financialColors;
    final status = bill.status();

    final Color badgeColor;
    switch (status) {
      case BillDueStatus.overdue:
        badgeColor = fColors.expense;
      case BillDueStatus.dueSoon:
        badgeColor = fColors.warning;
      case BillDueStatus.upcoming:
        badgeColor = fColors.income;
      case BillDueStatus.paused:
        badgeColor = colorScheme.onSurfaceVariant;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: bill.kind.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(bill.kind.icon, color: bill.kind.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bill.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${bill.kind.label} · ${bill.cycle.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.currency(
                        bill.amount,
                        currencyCode: currencyCode,
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      bill.cycle.shortLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    dueLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (bill.autoTrack)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Auto-track',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (bill.remindersEnabled)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Remind ${bill.reminderDaysBefore}d before',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: bill.isActive ? onMarkPaid : null,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                  label: const Text(AppStrings.markAsPaid),
                ),
                const Spacer(),
                IconButton(
                  tooltip: bill.isActive
                      ? AppStrings.pauseBill
                      : AppStrings.resumeBill,
                  onPressed: onToggleActive,
                  icon: Icon(
                    bill.isActive
                        ? Icons.pause_circle_outline_rounded
                        : Icons.play_circle_outline_rounded,
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.editTooltip,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: AppStrings.deleteTooltip,
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colorScheme.error,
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

class _RecurringBillFormDialog extends StatefulWidget {
  const _RecurringBillFormDialog({
    required this.currencySymbol,
    this.existing,
    this.presetKind,
    this.presetTitle,
  });

  final RecurringBillModel? existing;
  final RecurringBillKind? presetKind;
  final String? presetTitle;
  final String currencySymbol;

  @override
  State<_RecurringBillFormDialog> createState() =>
      _RecurringBillFormDialogState();
}

class _RecurringBillFormDialogState extends State<_RecurringBillFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late RecurringBillKind _kind;
  late ExpenseCategory _category;
  late BillingCycle _cycle;
  late PaymentMethod _paymentMethod;
  late DateTime _nextDueDate;
  late int _reminderDaysBefore;
  late bool _autoTrack;
  late bool _remindersEnabled;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _kind = existing?.kind ??
        widget.presetKind ??
        RecurringBillKind.recurringExpense;
    _category = existing?.category ?? _kind.defaultCategory;
    _cycle = existing?.cycle ?? BillingCycle.monthly;
    _paymentMethod = existing?.paymentMethod ?? PaymentMethod.card;
    _nextDueDate = existing?.nextDueDate ??
        DateTime.now().add(const Duration(days: 3));
    _reminderDaysBefore = existing?.reminderDaysBefore ?? 3;
    _autoTrack = existing?.autoTrack ?? true;
    _remindersEnabled = existing?.remindersEnabled ?? true;

    _titleController = TextEditingController(
      text: existing?.title ?? widget.presetTitle ?? '',
    );
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(2) : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _nextDueDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseCategories = ExpenseCategory.forType(TransactionType.expense);

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: Text(
        widget.existing == null
            ? AppStrings.addRecurringBill
            : AppStrings.editRecurringBill,
      ),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<RecurringBillKind>(
                initialValue: _kind,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: AppStrings.billKindLabel),
                items: RecurringBillKind.values.map((kind) {
                  return DropdownMenuItem(
                    value: kind,
                    child: Row(
                      children: [
                        Icon(kind.icon, size: 18, color: kind.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            kind.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _kind = val;
                    if (widget.existing == null) {
                      _category = val.defaultCategory;
                    }
                  });
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                maxLength: 120,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: AppStrings.titleLabel,
                  hintText: 'e.g. Apartment Rent, Fiber Internet, Netflix',
                  counterText: '',
                ),
                validator: (val) {
                  final trimmed = InputValidators.normalizeWhitespace(val ?? '');
                  if (trimmed.isEmpty) return AppStrings.errTitleRequired;
                  if (trimmed.length < 2) return AppStrings.errTitleShort;
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [DecimalTextInputFormatter(decimalRange: 2)],
                decoration: InputDecoration(
                  labelText: AppStrings.amountLabel,
                  prefixText: '${widget.currencySymbol} ',
                  hintText: AppStrings.amountHint,
                ),
                validator: InputValidators.validateAmount,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<BillingCycle>(
                      initialValue: _cycle,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: AppStrings.billingCycleLabel,
                      ),
                      items: BillingCycle.values.map((c) {
                        return DropdownMenuItem(
                          value: c,
                          child: Text(c.label),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _cycle = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<ExpenseCategory>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: AppStrings.categoryLabel,
                      ),
                      items: expenseCategories.map((c) {
                        return DropdownMenuItem(
                          value: c,
                          child: Text(c.label, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _category = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _pickDueDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: AppStrings.nextDueDateLabel,
                          prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                          DateFormat('MMM d, yyyy').format(_nextDueDate),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<PaymentMethod>(
                      initialValue: _paymentMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: AppStrings.paymentMethodLabel,
                      ),
                      items: PaymentMethod.values.map((m) {
                        return DropdownMenuItem(
                          value: m,
                          child: Text(m.label),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _paymentMethod = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _reminderDaysBefore,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.reminderDaysLabel,
                ),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('On due date')),
                  DropdownMenuItem(value: 1, child: Text('1 day before')),
                  DropdownMenuItem(value: 3, child: Text('3 days before')),
                  DropdownMenuItem(value: 5, child: Text('5 days before')),
                  DropdownMenuItem(value: 7, child: Text('7 days before')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _reminderDaysBefore = val);
                  }
                },
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.autoTrackToggleTitle),
                subtitle: const Text(AppStrings.autoTrackToggleSubtitle),
                value: _autoTrack,
                onChanged: (v) => setState(() => _autoTrack = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.remindersToggleTitle),
                subtitle: const Text(AppStrings.remindersToggleSubtitle),
                value: _remindersEnabled,
                onChanged: (v) => setState(() => _remindersEnabled = v),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _noteController,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: AppStrings.notesOptionalLabel,
                  counterText: '',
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
              final existing = widget.existing;
              final bill = RecurringBillModel(
                id: existing?.id ?? AppIds.uuidV4(),
                title:
                    InputValidators.normalizeWhitespace(_titleController.text),
                amount: double.parse(_amountController.text.trim()),
                kind: _kind,
                category: _category,
                paymentMethod: _paymentMethod,
                cycle: _cycle,
                nextDueDate: _nextDueDate,
                reminderDaysBefore: _reminderDaysBefore,
                autoTrack: _autoTrack,
                remindersEnabled: _remindersEnabled,
                isActive: existing?.isActive ?? true,
                lastPaidDate: existing?.lastPaidDate,
                note: InputValidators.normalizeWhitespace(_noteController.text),
              );
              Navigator.of(context).pop(bill);
            }
          },
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
