import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/budget_model.dart';
import '../models/recurring_bill_model.dart';
import '../models/transaction_model.dart';

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _transactionsKey = 'ledgerflow_transactions_v1';
  static const String _budgetsKey = 'ledgerflow_budgets_v1';
  static const String _recurringBillsKey = 'budgetly_recurring_bills_v1';
  static const String _settingsKey = 'ledgerflow_settings_v1';

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  Future<List<TransactionModel>> loadTransactions() async {
    final raw = _prefs.getString(_transactionsKey);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => TransactionModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTransactions(List<TransactionModel> transactions) async {
    final encoded = jsonEncode(transactions.map((t) => t.toJson()).toList());
    await _prefs.setString(_transactionsKey, encoded);
  }

  Future<List<BudgetModel>> loadBudgets() async {
    final raw = _prefs.getString(_budgetsKey);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => BudgetModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveBudgets(List<BudgetModel> budgets) async {
    final encoded = jsonEncode(budgets.map((b) => b.toJson()).toList());
    await _prefs.setString(_budgetsKey, encoded);
  }

  Future<List<RecurringBillModel>> loadRecurringBills() async {
    final raw = _prefs.getString(_recurringBillsKey);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map(
          (item) => RecurringBillModel.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> saveRecurringBills(List<RecurringBillModel> bills) async {
    final encoded = jsonEncode(bills.map((b) => b.toJson()).toList());
    await _prefs.setString(_recurringBillsKey, encoded);
  }

  Future<AppSettings> loadSettings() async {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null) return const AppSettings();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return AppSettings.fromJson(decoded);
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> clearAllData() async {
    await saveTransactions([]);
    await saveBudgets([]);
    await saveRecurringBills([]);
  }
}
