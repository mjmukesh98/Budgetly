import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/app_ids.dart';
import '../models/budget_model.dart';
import '../models/expense_category.dart';
import '../models/transaction_model.dart';
import '../services/analytics_service.dart';
import '../services/finance_repository.dart';

class BudgetProvider extends ChangeNotifier {
  BudgetProvider(
    this._repository, {
    AnalyticsService? analytics,
  }) : _analytics = analytics ?? const AnalyticsService();

  final FinanceRepository _repository;
  final AnalyticsService _analytics;
  StreamSubscription<List<BudgetModel>>? _subscription;

  List<BudgetModel> _budgets = [];
  bool _isLoading = true;

  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  bool get isLoading => _isLoading;

  Future<void> load({bool showLoader = true}) async {
    if (showLoader) {
      _isLoading = true;
      notifyListeners();
    }

    final previousSubscription = _subscription;
    _subscription = null;
    unawaited(previousSubscription?.cancel());
    final completer = Completer<void>();

    _subscription = _repository.watchBudgets().listen(
      (items) {
        _budgets = items;
        _isLoading = false;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
      onError: (_) {
        _isLoading = false;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );
  }

  Future<void> refresh() => load(showLoader: false);

  List<BudgetProgress> progressForMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    return _analytics.evaluateBudgets(_budgets, transactions, month);
  }

  double get totalAllocatedBudget =>
      _budgets.fold(0.0, (sum, item) => sum + item.monthlyLimit);

  Future<void> upsertBudget({
    required ExpenseCategory category,
    required double monthlyLimit,
    double alertThreshold = 0.8,
  }) async {
    final previous = _budgets;
    final existingIndex = _budgets.indexWhere((b) => b.category == category);
    final budget = existingIndex >= 0
        ? _budgets[existingIndex].copyWith(
            monthlyLimit: monthlyLimit,
            alertThreshold: alertThreshold,
          )
        : BudgetModel(
            id: AppIds.uuidV4(),
            category: category,
            monthlyLimit: monthlyLimit,
            alertThreshold: alertThreshold,
          );

    final updatedList = [..._budgets];
    if (existingIndex >= 0) {
      updatedList[existingIndex] = budget;
    } else {
      updatedList.add(budget);
    }
    _budgets = updatedList;
    notifyListeners();

    try {
      await _repository.upsertBudget(budget);
    } catch (_) {
      _budgets = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeBudget(String id) async {
    final previous = _budgets;
    _budgets = _budgets.where((b) => b.id != id).toList();
    notifyListeners();
    try {
      await _repository.removeBudget(id);
    } catch (_) {
      _budgets = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> reloadAfterReset() async {
    // Live stream updates automatically; keep method for API compatibility.
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
