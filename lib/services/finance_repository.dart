import '../models/app_settings.dart';
import '../models/budget_model.dart';
import '../models/transaction_model.dart';

abstract class FinanceRepository {
  Stream<List<TransactionModel>> watchTransactions();
  Stream<List<BudgetModel>> watchBudgets();
  Stream<AppSettings> watchSettings();

  Future<void> addTransaction(TransactionModel transaction);
  Future<void> updateTransaction(TransactionModel transaction);
  Future<void> deleteTransaction(String id);

  Future<void> upsertBudget(BudgetModel budget);
  Future<void> removeBudget(String id);

  Future<void> saveSettings(AppSettings settings);

  Future<void> clearAllData();
}
