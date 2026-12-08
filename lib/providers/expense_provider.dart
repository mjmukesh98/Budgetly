import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/app_strings.dart';
import '../models/expense_category.dart';
import '../models/transaction_model.dart';
import '../services/analytics_service.dart';
import '../services/finance_repository.dart';

enum TransactionFilterType { all, expense, income }

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider(
    this._repository, {
    AnalyticsService? analytics,
    DateTime? initialMonth,
  })  : _analytics = analytics ?? const AnalyticsService(),
        _selectedMonth = DateTime(
          (initialMonth ?? DateTime.now()).year,
          (initialMonth ?? DateTime.now()).month,
          1,
        );

  final FinanceRepository _repository;
  final AnalyticsService _analytics;
  StreamSubscription<List<TransactionModel>>? _subscription;

  List<TransactionModel> _transactions = [];
  DateTime _selectedMonth;
  String _searchQuery = '';
  TransactionFilterType _filterType = TransactionFilterType.all;
  ExpenseCategory? _selectedCategoryFilter;
  bool _isLoading = true;
  String? _errorMessage;

  List<TransactionModel> get allTransactions => List.unmodifiable(_transactions);
  DateTime get selectedMonth => _selectedMonth;
  String get searchQuery => _searchQuery;
  TransactionFilterType get filterType => _filterType;
  ExpenseCategory? get selectedCategoryFilter => _selectedCategoryFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<TransactionModel> get monthlyTransactions =>
      _analytics.transactionsForMonth(_transactions, _selectedMonth);

  List<TransactionModel> get filteredMonthlyTransactions {
    return monthlyTransactions.where((tx) {
      if (_filterType == TransactionFilterType.expense && !tx.isExpense) {
        return false;
      }
      if (_filterType == TransactionFilterType.income && !tx.isIncome) {
        return false;
      }
      if (_selectedCategoryFilter != null &&
          tx.category != _selectedCategoryFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final matchesTitle = tx.title.toLowerCase().contains(q);
        final matchesCategory = tx.category.label.toLowerCase().contains(q);
        final matchesNote = tx.note.toLowerCase().contains(q);
        if (!matchesTitle && !matchesCategory && !matchesNote) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  MonthlySummary get currentMonthSummary =>
      _analytics.summarizeMonth(_transactions, _selectedMonth);

  List<CategoryBreakdown> get currentMonthBreakdown =>
      _analytics.expenseBreakdownForMonth(_transactions, _selectedMonth);

  List<MonthlyCashflowPoint> get cashflowTrend =>
      _analytics.cashflowTrend(_transactions, _selectedMonth);

  List<WeeklyCashflowPoint> get weeklyCashflow =>
      _analytics.weeklyCashflowForMonth(_transactions, _selectedMonth);

  MonthlyExpenseComparison get monthlyExpenseComparison =>
      _analytics.compareWithPreviousMonth(_transactions, _selectedMonth);

  List<CategoryTrend> get categoryTrends =>
      _analytics.categoryTrendsForMonth(_transactions, _selectedMonth);

  ExpenseTrendReport get expenseTrendReport =>
      _analytics.expenseTrendReport(_transactions, _selectedMonth);

  double get averageDailyExpense =>
      _analytics.averageDailyExpense(_transactions, _selectedMonth);

  Future<void> load({bool showLoader = true}) async {
    if (showLoader) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    final previousSubscription = _subscription;
    _subscription = null;
    unawaited(previousSubscription?.cancel());
    final completer = Completer<void>();

    _subscription = _repository.watchTransactions().listen(
      (items) {
        _transactions = [...items]..sort((a, b) => b.date.compareTo(a.date));
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
      onError: (Object error) {
        debugPrint('Firestore transaction sync error: $error');
        _isLoading = false;
        _errorMessage = AppStrings.errSyncFailed;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );
  }

  Future<void> refresh() => load(showLoader: _errorMessage != null);

  void previousMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    notifyListeners();
  }

  void nextMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month, 1);
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterType(TransactionFilterType type) {
    if (_filterType == type) return;
    _filterType = type;
    notifyListeners();
  }

  void setCategoryFilter(ExpenseCategory? category) {
    if (_selectedCategoryFilter == category) {
      _selectedCategoryFilter = null;
    } else {
      _selectedCategoryFilter = category;
    }
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterType = TransactionFilterType.all;
    _selectedCategoryFilter = null;
    notifyListeners();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    final previous = _transactions;
    _transactions = [transaction, ..._transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    try {
      await _repository.addTransaction(transaction);
    } catch (_) {
      _transactions = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    final previous = _transactions;
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      final copy = [..._transactions];
      copy[index] = updated;
      copy.sort((a, b) => b.date.compareTo(a.date));
      _transactions = copy;
      notifyListeners();
    }
    try {
      await _repository.updateTransaction(updated);
    } catch (_) {
      _transactions = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<TransactionModel?> deleteTransaction(String id) async {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index == -1) return null;
    final previous = _transactions;
    final removed = _transactions[index];
    _transactions = [..._transactions]..removeAt(index);
    notifyListeners();
    try {
      await _repository.deleteTransaction(id);
      return removed;
    } catch (_) {
      _transactions = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> restoreTransaction(TransactionModel transaction) async {
    if (_transactions.any((t) => t.id == transaction.id)) return;
    final previous = _transactions;
    _transactions = [transaction, ..._transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    try {
      await _repository.addTransaction(transaction);
    } catch (_) {
      _transactions = previous;
      notifyListeners();
      rethrow;
    }
  }

  TransactionModel? findById(String id) {
    for (final tx in _transactions) {
      if (tx.id == id) return tx;
    }
    return null;
  }

  Future<void> clearAll() async {
    await _repository.clearAllData();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
