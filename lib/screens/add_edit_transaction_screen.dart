import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/app_ids.dart';
import '../core/utils/formatters.dart';
import '../core/utils/input_validators.dart';
import '../core/utils/responsive.dart';
import '../models/expense_category.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/no_internet_dialog.dart';

class AddEditTransactionScreen extends StatefulWidget {
  const AddEditTransactionScreen({
    super.key,
    this.existingTransaction,
    this.initialType,
  });

  final TransactionModel? existingTransaction;
  final TransactionType? initialType;

  @override
  State<AddEditTransactionScreen> createState() =>
      _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends State<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late ExpenseCategory _category;
  late DateTime _selectedDate;
  late PaymentMethod _paymentMethod;
  bool _isSaving = false;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTransaction;
    _type = tx?.type ?? widget.initialType ?? TransactionType.expense;
    _category = tx?.category ??
        (_type == TransactionType.income
            ? ExpenseCategory.salary
            : ExpenseCategory.food);
    _selectedDate = tx?.date ?? DateTime.now();
    _paymentMethod = tx?.paymentMethod ?? PaymentMethod.card;
    _titleController = TextEditingController(text: tx?.title ?? '');
    _amountController = TextEditingController(
      text: tx != null
          ? (tx.amount % 1 == 0
              ? tx.amount.toStringAsFixed(0)
              : tx.amount.toStringAsFixed(2))
          : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType newType) {
    if (_type == newType) return;
    final available = ExpenseCategory.forType(newType);
    setState(() {
      _type = newType;
      if (!available.contains(_category)) {
        _category = available.first;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    if (!await ensureInternetConnection(context)) return;
    if (!mounted) return;

    setState(() => _isSaving = true);
    final amount = double.parse(_amountController.text.trim());
    final title = InputValidators.normalizeWhitespace(_titleController.text);
    final note = _noteController.text.trim();

    final provider = context.read<ExpenseProvider>();
    final tx = TransactionModel(
      id: widget.existingTransaction?.id ?? AppIds.uuidV4(),
      title: title,
      amount: amount,
      type: _type,
      category: _category,
      date: _selectedDate,
      paymentMethod: _paymentMethod,
      note: note,
    );

    try {
      if (_isEditing) {
        await provider.updateTransaction(tx);
      } else {
        await provider.addTransaction(tx);
        provider.setSelectedMonth(_selectedDate);
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('Failed to save transaction: $e');
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppFeedback.showError(context, AppStrings.errSaveTransaction);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final currencyCode = context.watch<SettingsProvider>().currencyCode;
    final symbol = AppFormatters.symbolFor(currencyCode);
    final categories = ExpenseCategory.forType(_type);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? AppStrings.editTransaction : AppStrings.newTransaction,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ResponsiveContentContainer(
            maxWidth: 620,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<TransactionType>(
                    segments: [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: const Text(AppStrings.expense),
                        icon: Icon(
                          Icons.arrow_upward_rounded,
                          color: fColors.expense,
                        ),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: const Text(AppStrings.income),
                        icon: Icon(
                          Icons.arrow_downward_rounded,
                          color: fColors.income,
                        ),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (values) => _onTypeChanged(values.first),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      DecimalTextInputFormatter(decimalRange: 2),
                    ],
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      labelText: AppStrings.amountLabel,
                      prefixText: '$symbol ',
                      hintText: AppStrings.amountHint,
                    ),
                    validator: InputValidators.validateAmount,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _titleController,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: AppStrings.titleLabel,
                      hintText: AppStrings.titleHint,
                      prefixIcon: Icon(Icons.edit_note_rounded),
                      counterText: '',
                    ),
                    validator: InputValidators.validateTitle,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppStrings.categoryLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((cat) {
                      final selected = _category == cat;
                      return ChoiceChip(
                        selected: selected,
                        avatar: Icon(
                          cat.icon,
                          size: 17,
                          color: selected ? null : cat.color,
                        ),
                        label: Text(cat.label),
                        onSelected: (_) => setState(() => _category = cat),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppStrings.paymentMethodAndDate,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PaymentMethod.values.map((method) {
                      return ChoiceChip(
                        selected: _paymentMethod == method,
                        label: Text(method.label),
                        onSelected: (_) =>
                            setState(() => _paymentMethod = method),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: AppStrings.dateLabel,
                        prefixIcon: Icon(Icons.calendar_today_rounded),
                        suffixIcon: Icon(Icons.chevron_right_rounded),
                      ),
                      child: Text(
                        AppFormatters.fullDateTime(_selectedDate),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _noteController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 2,
                    decoration: const InputDecoration(
                      labelText: AppStrings.notesOptionalLabel,
                      hintText: AppStrings.notesOptionalHint,
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 26),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _submit,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(
                      _isEditing
                          ? AppStrings.saveChanges
                          : AppStrings.saveTransaction,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
