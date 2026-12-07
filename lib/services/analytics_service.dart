import '../models/budget_model.dart';
import '../models/expense_category.dart';
import '../models/transaction_model.dart';

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.count,
  });

  final ExpenseCategory category;
  final double amount;
  final double percentage;
  final int count;
}

class MonthlyCashflowPoint {
  const MonthlyCashflowPoint({
    required this.month,
    required this.income,
    required this.expense,
  });

  final DateTime month;
  final double income;
  final double expense;

  double get net => income - expense;
}

class MonthlySummary {
  const MonthlySummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.transactionCount,
  });

  final double totalIncome;
  final double totalExpense;
  final int transactionCount;

  double get netBalance => totalIncome - totalExpense;

  double get savingsRate {
    if (totalIncome <= 0) return 0.0;
    return ((totalIncome - totalExpense) / totalIncome).clamp(-1.0, 1.0);
  }
}

class AnalyticsService {
  const AnalyticsService();

  List<TransactionModel> transactionsForMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    return transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  MonthlySummary summarizeMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final monthly = transactionsForMonth(transactions, month);
    double income = 0;
    double expense = 0;
    for (final tx in monthly) {
      if (tx.isIncome) {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }
    return MonthlySummary(
      totalIncome: income,
      totalExpense: expense,
      transactionCount: monthly.length,
    );
  }

  List<CategoryBreakdown> expenseBreakdownForMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final monthlyExpenses = transactionsForMonth(transactions, month)
        .where((t) => t.isExpense)
        .toList();

    final double totalExpense =
        monthlyExpenses.fold(0.0, (sum, tx) => sum + tx.amount);

    if (totalExpense <= 0) return const [];

    final Map<ExpenseCategory, double> totals = {};
    final Map<ExpenseCategory, int> counts = {};

    for (final tx in monthlyExpenses) {
      totals[tx.category] = (totals[tx.category] ?? 0.0) + tx.amount;
      counts[tx.category] = (counts[tx.category] ?? 0) + 1;
    }

    final result = totals.entries.map((entry) {
      return CategoryBreakdown(
        category: entry.key,
        amount: entry.value,
        percentage: entry.value / totalExpense,
        count: counts[entry.key] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    return result;
  }

  List<MonthlyCashflowPoint> cashflowTrend(
    List<TransactionModel> transactions,
    DateTime anchorMonth, {
    int monthsCount = 6,
  }) {
    final points = <MonthlyCashflowPoint>[];
    for (int i = monthsCount - 1; i >= 0; i--) {
      final monthDate = DateTime(anchorMonth.year, anchorMonth.month - i, 1);
      final summary = summarizeMonth(transactions, monthDate);
      points.add(
        MonthlyCashflowPoint(
          month: monthDate,
          income: summary.totalIncome,
          expense: summary.totalExpense,
        ),
      );
    }
    return points;
  }

  List<BudgetProgress> evaluateBudgets(
    List<BudgetModel> budgets,
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final monthlyExpenses = transactionsForMonth(transactions, month)
        .where((t) => t.isExpense)
        .toList();

    final Map<ExpenseCategory, double> spentByCategory = {};
    for (final tx in monthlyExpenses) {
      spentByCategory[tx.category] =
          (spentByCategory[tx.category] ?? 0.0) + tx.amount;
    }

    final progressList = budgets.map((budget) {
      return BudgetProgress(
        budget: budget,
        spent: spentByCategory[budget.category] ?? 0.0,
      );
    }).toList()
      ..sort((a, b) => b.ratio.compareTo(a.ratio));

    return progressList;
  }

  double averageDailyExpense(
    List<TransactionModel> transactions,
    DateTime month, {
    DateTime? referenceNow,
  }) {
    final summary = summarizeMonth(transactions, month);
    if (summary.totalExpense <= 0) return 0;

    final now = referenceNow ?? DateTime.now();
    final isCurrentMonth = now.year == month.year && now.month == month.month;
    final daysElapsed = isCurrentMonth
        ? now.day.clamp(1, 31)
        : DateTime(month.year, month.month + 1, 0).day;

    return summary.totalExpense / daysElapsed;
  }
}
