import 'package:flutter/foundation.dart';

import '../core/constants/app_strings.dart';
import 'expense_category.dart';

enum PaymentMethod {
  card(AppStrings.methodCard),
  upi(AppStrings.methodUpi),
  cash(AppStrings.methodCash),
  wallet(AppStrings.methodWallet);

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromName(String? value) {
    return PaymentMethod.values.firstWhere(
      (m) => m.name == value,
      orElse: () => PaymentMethod.card,
    );
  }
}

@immutable
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.paymentMethod = PaymentMethod.card,
    this.note = '',
  });

  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final ExpenseCategory category;
  final DateTime date;
  final PaymentMethod paymentMethod;
  final String note;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  double get signedAmount => isIncome ? amount : -amount;

  TransactionModel copyWith({
    String? id,
    String? title,
    double? amount,
    TransactionType? type,
    ExpenseCategory? category,
    DateTime? date,
    PaymentMethod? paymentMethod,
    String? note,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type.name,
      'category': category.name,
      'date': date.toIso8601String(),
      'paymentMethod': paymentMethod.name,
      'note': note,
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String?;
    final type = typeName == TransactionType.income.name
        ? TransactionType.income
        : TransactionType.expense;

    return TransactionModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: type,
      category: ExpenseCategory.fromName(json['category'] as String?),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      paymentMethod: PaymentMethod.fromName(json['paymentMethod'] as String?),
      note: json['note'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionModel &&
        other.id == id &&
        other.title == title &&
        other.amount == amount &&
        other.type == type &&
        other.category == category &&
        other.date == date &&
        other.paymentMethod == paymentMethod &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        amount,
        type,
        category,
        date,
        paymentMethod,
        note,
      );
}
