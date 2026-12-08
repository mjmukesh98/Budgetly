import 'dart:math' as math;

import '../models/budget_model.dart';
import '../models/expense_category.dart';
import '../models/transaction_model.dart';

enum TrendDirection { increasing, decreasing, stable }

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

class WeeklyCashflowPoint {
  const WeeklyCashflowPoint({
    required this.weekNumber,
    required this.label,
    required this.rangeLabel,
    required this.income,
    required this.expense,
  });

  final int weekNumber;
  final String label;
  final String rangeLabel;
  final double income;
  final double expense;

  double get net => income - expense;
}

class MonthlyExpenseComparison {
  const MonthlyExpenseComparison({
    required this.currentMonth,
    required this.previousMonth,
    required this.currentExpense,
    required this.previousExpense,
    required this.currentIncome,
    required this.previousIncome,
    required this.direction,
    this.percentageChange,
  });

  final DateTime currentMonth;
  final DateTime previousMonth;
  final double currentExpense;
  final double previousExpense;
  final double currentIncome;
  final double previousIncome;
  final TrendDirection direction;
  final double? percentageChange;

  double get difference => currentExpense - previousExpense;
}

class CategoryTrend {
  const CategoryTrend({
    required this.category,
    required this.currentAmount,
    required this.previousAmount,
    required this.direction,
    this.percentageChange,
  });

  final ExpenseCategory category;
  final double currentAmount;
  final double previousAmount;
  final TrendDirection direction;
  final double? percentageChange;

  double get difference => currentAmount - previousAmount;
}

class ExpenseTrendReport {
  const ExpenseTrendReport({
    required this.comparison,
    required this.increasingCategories,
    required this.decreasingCategories,
    required this.averageMonthlyExpense,
    this.highestSpendWeek,
  });

  final MonthlyExpenseComparison comparison;
  final List<CategoryTrend> increasingCategories;
  final List<CategoryTrend> decreasingCategories;
  final double averageMonthlyExpense;
  final WeeklyCashflowPoint? highestSpendWeek;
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

  List<WeeklyCashflowPoint> weeklyCashflowForMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final normalizedMonth = DateTime(month.year, month.month, 1);
    final daysInMonth =
        DateTime(normalizedMonth.year, normalizedMonth.month + 1, 0).day;
    final weekCount = daysInMonth > 28 ? 5 : 4;

    final incomes = List<double>.filled(weekCount, 0.0);
    final expenses = List<double>.filled(weekCount, 0.0);

    for (final tx in transactionsForMonth(transactions, normalizedMonth)) {
      final weekIndex = ((tx.date.day - 1) ~/ 7).clamp(0, weekCount - 1);
      if (tx.isIncome) {
        incomes[weekIndex] += tx.amount;
      } else {
        expenses[weekIndex] += tx.amount;
      }
    }

    return List<WeeklyCashflowPoint>.generate(weekCount, (index) {
      final startDay = index * 7 + 1;
      final endDay = math.min((index + 1) * 7, daysInMonth);
      final rangeLabel =
          startDay == endDay ? '$startDay' : '$startDay-$endDay';
      return WeeklyCashflowPoint(
        weekNumber: index + 1,
        label: 'W${index + 1}',
        rangeLabel: rangeLabel,
        income: incomes[index],
        expense: expenses[index],
      );
    });
  }

  MonthlyExpenseComparison compareWithPreviousMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final currentMonth = DateTime(month.year, month.month, 1);
    final previousMonth = DateTime(month.year, month.month - 1, 1);
    final currentSummary = summarizeMonth(transactions, currentMonth);
    final previousSummary = summarizeMonth(transactions, previousMonth);

    final double? pctChange;
    if (previousSummary.totalExpense > 0) {
      pctChange = (currentSummary.totalExpense - previousSummary.totalExpense) /
          previousSummary.totalExpense;
    } else if (currentSummary.totalExpense == 0) {
      pctChange = 0.0;
    } else {
      pctChange = null;
    }

    final direction = _classifyTrend(
      current: currentSummary.totalExpense,
      previous: previousSummary.totalExpense,
      pctChange: pctChange,
    );

    return MonthlyExpenseComparison(
      currentMonth: currentMonth,
      previousMonth: previousMonth,
      currentExpense: currentSummary.totalExpense,
      previousExpense: previousSummary.totalExpense,
      currentIncome: currentSummary.totalIncome,
      previousIncome: previousSummary.totalIncome,
      direction: direction,
      percentageChange: pctChange,
    );
  }

  List<CategoryTrend> categoryTrendsForMonth(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final currentMonth = DateTime(month.year, month.month, 1);
    final previousMonth = DateTime(month.year, month.month - 1, 1);

    final currentTotals = <ExpenseCategory, double>{};
    for (final tx in transactionsForMonth(transactions, currentMonth)) {
      if (tx.isExpense) {
        currentTotals[tx.category] =
            (currentTotals[tx.category] ?? 0.0) + tx.amount;
      }
    }

    final previousTotals = <ExpenseCategory, double>{};
    for (final tx in transactionsForMonth(transactions, previousMonth)) {
      if (tx.isExpense) {
        previousTotals[tx.category] =
            (previousTotals[tx.category] ?? 0.0) + tx.amount;
      }
    }

    final categories = <ExpenseCategory>{
      ...currentTotals.keys,
      ...previousTotals.keys,
    };

    final trends = categories.map((category) {
      final current = currentTotals[category] ?? 0.0;
      final previous = previousTotals[category] ?? 0.0;
      final double? pctChange;
      if (previous > 0) {
        pctChange = (current - previous) / previous;
      } else if (current == 0) {
        pctChange = 0.0;
      } else {
        pctChange = null;
      }

      return CategoryTrend(
        category: category,
        currentAmount: current,
        previousAmount: previous,
        direction: _classifyTrend(
          current: current,
          previous: previous,
          pctChange: pctChange,
        ),
        percentageChange: pctChange,
      );
    }).toList()
      ..sort((a, b) => b.difference.abs().compareTo(a.difference.abs()));

    return trends;
  }

  ExpenseTrendReport expenseTrendReport(
    List<TransactionModel> transactions,
    DateTime month,
  ) {
    final comparison = compareWithPreviousMonth(transactions, month);
    final categoryTrends = categoryTrendsForMonth(transactions, month);

    final increasing = categoryTrends
        .where((t) => t.direction == TrendDirection.increasing)
        .toList()
      ..sort((a, b) => b.difference.compareTo(a.difference));

    final decreasing = categoryTrends
        .where((t) => t.direction == TrendDirection.decreasing)
        .toList()
      ..sort((a, b) => a.difference.compareTo(b.difference));

    final weekly = weeklyCashflowForMonth(transactions, month);
    WeeklyCashflowPoint? highestWeek;
    for (final w in weekly) {
      if (w.expense > 0 &&
          (highestWeek == null || w.expense > highestWeek.expense)) {
        highestWeek = w;
      }
    }

    final sixMonths = cashflowTrend(transactions, month);
    final activeMonths = sixMonths.where((p) => p.expense > 0).toList();
    final avgMonthlyExpense = activeMonths.isEmpty
        ? 0.0
        : activeMonths.fold<double>(0.0, (s, p) => s + p.expense) /
            activeMonths.length;

    return ExpenseTrendReport(
      comparison: comparison,
      increasingCategories: increasing,
      decreasingCategories: decreasing,
      averageMonthlyExpense: avgMonthlyExpense,
      highestSpendWeek: highestWeek,
    );
  }

  static TrendDirection _classifyTrend({
    required double current,
    required double previous,
    required double? pctChange,
  }) {
    final diff = current - previous;
    if (diff.abs() < 0.01) return TrendDirection.stable;
    if (previous <= 0 && current > 0) return TrendDirection.increasing;
    if (pctChange != null && pctChange.abs() < 0.02) {
      return TrendDirection.stable;
    }
    return diff > 0 ? TrendDirection.increasing : TrendDirection.decreasing;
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
