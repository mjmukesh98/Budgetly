import 'package:flutter/foundation.dart';

import 'expense_category.dart';

enum BudgetHealth { healthy, warning, exceeded }

@immutable
class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.category,
    required this.monthlyLimit,
    this.alertThreshold = 0.8,
  });

  final String id;
  final ExpenseCategory category;
  final double monthlyLimit;
  final double alertThreshold;

  BudgetModel copyWith({
    String? id,
    ExpenseCategory? category,
    double? monthlyLimit,
    double? alertThreshold,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      category: category ?? this.category,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      alertThreshold: alertThreshold ?? this.alertThreshold,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.name,
      'monthlyLimit': monthlyLimit,
      'alertThreshold': alertThreshold,
    };
  }

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: json['id'] as String? ?? '',
      category: ExpenseCategory.fromName(json['category'] as String?),
      monthlyLimit: (json['monthlyLimit'] as num?)?.toDouble() ?? 0.0,
      alertThreshold: (json['alertThreshold'] as num?)?.toDouble() ?? 0.8,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetModel &&
        other.id == id &&
        other.category == category &&
        other.monthlyLimit == monthlyLimit &&
        other.alertThreshold == alertThreshold;
  }

  @override
  int get hashCode => Object.hash(id, category, monthlyLimit, alertThreshold);
}

@immutable
class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.spent,
  });

  final BudgetModel budget;
  final double spent;

  double get remaining => budget.monthlyLimit - spent;

  double get ratio =>
      budget.monthlyLimit <= 0 ? 0.0 : (spent / budget.monthlyLimit);

  double get clampedRatio => ratio.clamp(0.0, 1.0);

  BudgetHealth get health {
    if (ratio >= 1.0) return BudgetHealth.exceeded;
    if (ratio >= budget.alertThreshold) return BudgetHealth.warning;
    return BudgetHealth.healthy;
  }
}
