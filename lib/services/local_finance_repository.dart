import 'dart:async';

import '../models/app_settings.dart';
import '../models/budget_model.dart';
import '../models/recurring_bill_model.dart';
import '../models/transaction_model.dart';
import 'finance_repository.dart';
import 'storage_service.dart';

class LocalFinanceRepository implements FinanceRepository {
  LocalFinanceRepository(this._storage);

  final StorageService _storage;

  final _txController = StreamController<List<TransactionModel>>.broadcast();
  final _budgetController = StreamController<List<BudgetModel>>.broadcast();
  final _billController = StreamController<List<RecurringBillModel>>.broadcast();
  final _settingsController = StreamController<AppSettings>.broadcast();

  List<TransactionModel> _transactions = [];
  List<BudgetModel> _budgets = [];
  List<RecurringBillModel> _bills = [];
  AppSettings _settings = const AppSettings();
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _transactions = await _storage.loadTransactions();
    _budgets = await _storage.loadBudgets();
    _bills = await _storage.loadRecurringBills();
    _settings = await _storage.loadSettings();
    _initialized = true;
  }

  @override
  Stream<List<TransactionModel>> watchTransactions() => _watchWithInitial(
        () => List.unmodifiable(_transactions),
        _txController.stream,
      );

  @override
  Stream<List<BudgetModel>> watchBudgets() => _watchWithInitial(
        () => List.unmodifiable(_budgets),
        _budgetController.stream,
      );

  @override
  Stream<List<RecurringBillModel>> watchRecurringBills() => _watchWithInitial(
        () => List.unmodifiable(_bills),
        _billController.stream,
      );

  @override
  Stream<AppSettings> watchSettings() => _watchWithInitial(
        () => _settings,
        _settingsController.stream,
      );

  Stream<T> _watchWithInitial<T>(
    T Function() currentValue,
    Stream<T> updates,
  ) {
    late final StreamController<T> controller;
    StreamSubscription<T>? sub;
    controller = StreamController<T>(
      sync: true,
      onListen: () async {
        await _ensureInitialized();
        if (controller.isClosed) return;
        controller.add(currentValue());
        sub = updates.listen(
          controller.add,
          onError: controller.addError,
        );
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> addTransaction(TransactionModel transaction) async {
    await _ensureInitialized();
    _transactions = [transaction, ..._transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    _txController.add(List.unmodifiable(_transactions));
    await _storage.saveTransactions(_transactions);
  }

  @override
  Future<void> updateTransaction(TransactionModel transaction) async {
    await _ensureInitialized();
    final idx = _transactions.indexWhere((t) => t.id == transaction.id);
    if (idx == -1) return;
    final copy = [..._transactions];
    copy[idx] = transaction;
    copy.sort((a, b) => b.date.compareTo(a.date));
    _transactions = copy;
    _txController.add(List.unmodifiable(_transactions));
    await _storage.saveTransactions(_transactions);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _ensureInitialized();
    _transactions = _transactions.where((t) => t.id != id).toList();
    _txController.add(List.unmodifiable(_transactions));
    await _storage.saveTransactions(_transactions);
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    await _ensureInitialized();
    final idx = _budgets.indexWhere((b) => b.category == budget.category);
    final copy = [..._budgets];
    if (idx >= 0) {
      copy[idx] = copy[idx].copyWith(
        monthlyLimit: budget.monthlyLimit,
        alertThreshold: budget.alertThreshold,
      );
    } else {
      copy.add(budget);
    }
    _budgets = copy;
    _budgetController.add(List.unmodifiable(_budgets));
    await _storage.saveBudgets(_budgets);
  }

  @override
  Future<void> removeBudget(String id) async {
    await _ensureInitialized();
    _budgets = _budgets.where((b) => b.id != id).toList();
    _budgetController.add(List.unmodifiable(_budgets));
    await _storage.saveBudgets(_budgets);
  }

  @override
  Future<void> upsertRecurringBill(RecurringBillModel bill) async {
    await _ensureInitialized();
    final idx = _bills.indexWhere((b) => b.id == bill.id);
    final copy = [..._bills];
    if (idx >= 0) {
      copy[idx] = bill;
    } else {
      copy.add(bill);
    }
    copy.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    _bills = copy;
    _billController.add(List.unmodifiable(_bills));
    await _storage.saveRecurringBills(_bills);
  }

  @override
  Future<void> removeRecurringBill(String id) async {
    await _ensureInitialized();
    _bills = _bills.where((b) => b.id != id).toList();
    _billController.add(List.unmodifiable(_bills));
    await _storage.saveRecurringBills(_bills);
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await _ensureInitialized();
    _settings = settings;
    _settingsController.add(_settings);
    await _storage.saveSettings(settings);
  }

  @override
  Future<void> clearAllData() async {
    await _storage.clearAllData();
    _transactions = [];
    _budgets = [];
    _bills = [];
    _txController.add(const []);
    _budgetController.add(const []);
    _billController.add(const []);
  }

  void dispose() {
    _txController.close();
    _budgetController.close();
    _billController.close();
    _settingsController.close();
  }
}
