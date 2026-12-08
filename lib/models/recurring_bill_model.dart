import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import 'expense_category.dart';
import 'transaction_model.dart';

enum RecurringBillKind {
  rent(
    label: AppStrings.billKindRent,
    icon: Icons.home_work_rounded,
    color: AppColors.catBills,
    defaultCategory: ExpenseCategory.bills,
  ),
  electricity(
    label: AppStrings.billKindElectricity,
    icon: Icons.bolt_rounded,
    color: AppColors.warningLight,
    defaultCategory: ExpenseCategory.bills,
  ),
  internet(
    label: AppStrings.billKindInternet,
    icon: Icons.wifi_rounded,
    color: AppColors.catTransport,
    defaultCategory: ExpenseCategory.bills,
  ),
  subscription(
    label: AppStrings.billKindSubscription,
    icon: Icons.autorenew_rounded,
    color: AppColors.catEntertainment,
    defaultCategory: ExpenseCategory.entertainment,
  ),
  recurringExpense(
    label: AppStrings.billKindRecurring,
    icon: Icons.repeat_rounded,
    color: AppColors.catOther,
    defaultCategory: ExpenseCategory.other,
  );

  const RecurringBillKind({
    required this.label,
    required this.icon,
    required this.color,
    required this.defaultCategory,
  });

  final String label;
  final IconData icon;
  final Color color;
  final ExpenseCategory defaultCategory;

  static RecurringBillKind fromName(String? value) {
    return RecurringBillKind.values.firstWhere(
      (k) => k.name == value,
      orElse: () => RecurringBillKind.recurringExpense,
    );
  }
}

enum BillingCycle {
  weekly(label: AppStrings.cycleWeekly, shortLabel: '/wk'),
  monthly(label: AppStrings.cycleMonthly, shortLabel: '/mo'),
  quarterly(label: AppStrings.cycleQuarterly, shortLabel: '/qtr'),
  yearly(label: AppStrings.cycleYearly, shortLabel: '/yr');

  const BillingCycle({
    required this.label,
    required this.shortLabel,
  });

  final String label;
  final String shortLabel;

  DateTime nextDate(DateTime from) {
    switch (this) {
      case BillingCycle.weekly:
        return DateTime(from.year, from.month, from.day + 7);
      case BillingCycle.monthly:
        return _addMonthsClamped(from, 1);
      case BillingCycle.quarterly:
        return _addMonthsClamped(from, 3);
      case BillingCycle.yearly:
        return _addMonthsClamped(from, 12);
    }
  }

  double monthlyEquivalent(double amount) {
    switch (this) {
      case BillingCycle.weekly:
        return amount * 52 / 12;
      case BillingCycle.monthly:
        return amount;
      case BillingCycle.quarterly:
        return amount / 3;
      case BillingCycle.yearly:
        return amount / 12;
    }
  }

  static DateTime _addMonthsClamped(DateTime date, int monthsToAdd) {
    final totalMonths = (date.year * 12 + (date.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDayInTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay =
        date.day > maxDayInTargetMonth ? maxDayInTargetMonth : date.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  static BillingCycle fromName(String? value) {
    return BillingCycle.values.firstWhere(
      (c) => c.name == value,
      orElse: () => BillingCycle.monthly,
    );
  }
}

enum BillDueStatus { overdue, dueSoon, upcoming, paused }

@immutable
class RecurringBillModel {
  const RecurringBillModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.kind,
    required this.category,
    required this.nextDueDate,
    this.paymentMethod = PaymentMethod.card,
    this.cycle = BillingCycle.monthly,
    this.reminderDaysBefore = 3,
    this.autoTrack = true,
    this.remindersEnabled = true,
    this.isActive = true,
    this.lastPaidDate,
    this.note = '',
  });

  final String id;
  final String title;
  final double amount;
  final RecurringBillKind kind;
  final ExpenseCategory category;
  final PaymentMethod paymentMethod;
  final BillingCycle cycle;
  final DateTime nextDueDate;
  final int reminderDaysBefore;
  final bool autoTrack;
  final bool remindersEnabled;
  final bool isActive;
  final DateTime? lastPaidDate;
  final String note;

  double get monthlyEquivalent => isActive ? cycle.monthlyEquivalent(amount) : 0;

  int daysUntilDue([DateTime? referenceNow]) {
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  BillDueStatus status([DateTime? referenceNow]) {
    if (!isActive) return BillDueStatus.paused;
    final days = daysUntilDue(referenceNow);
    if (days < 0) return BillDueStatus.overdue;
    if (days <= reminderDaysBefore) return BillDueStatus.dueSoon;
    return BillDueStatus.upcoming;
  }

  bool shouldRemind([DateTime? referenceNow]) {
    if (!isActive || !remindersEnabled) return false;
    return daysUntilDue(referenceNow) <= reminderDaysBefore;
  }

  bool isDueNow([DateTime? referenceNow]) {
    if (!isActive) return false;
    return daysUntilDue(referenceNow) <= 0;
  }

  RecurringBillModel copyWith({
    String? id,
    String? title,
    double? amount,
    RecurringBillKind? kind,
    ExpenseCategory? category,
    PaymentMethod? paymentMethod,
    BillingCycle? cycle,
    DateTime? nextDueDate,
    int? reminderDaysBefore,
    bool? autoTrack,
    bool? remindersEnabled,
    bool? isActive,
    DateTime? lastPaidDate,
    bool clearLastPaidDate = false,
    String? note,
  }) {
    return RecurringBillModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cycle: cycle ?? this.cycle,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      autoTrack: autoTrack ?? this.autoTrack,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      isActive: isActive ?? this.isActive,
      lastPaidDate:
          clearLastPaidDate ? null : (lastPaidDate ?? this.lastPaidDate),
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'kind': kind.name,
      'category': category.name,
      'paymentMethod': paymentMethod.name,
      'cycle': cycle.name,
      'nextDueDate': nextDueDate.toIso8601String(),
      'reminderDaysBefore': reminderDaysBefore,
      'autoTrack': autoTrack,
      'remindersEnabled': remindersEnabled,
      'isActive': isActive,
      'lastPaidDate': lastPaidDate?.toIso8601String(),
      'note': note,
    };
  }

  factory RecurringBillModel.fromJson(Map<String, dynamic> json) {
    final parsedDue = DateTime.tryParse(json['nextDueDate']?.toString() ?? '');
    final parsedPaid = json['lastPaidDate'] != null
        ? DateTime.tryParse(json['lastPaidDate'].toString())
        : null;
    final kind = RecurringBillKind.fromName(json['kind'] as String?);
    return RecurringBillModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      kind: kind,
      category: json['category'] != null
          ? ExpenseCategory.fromName(json['category'] as String?)
          : kind.defaultCategory,
      paymentMethod:
          PaymentMethod.fromName(json['paymentMethod'] as String?),
      cycle: BillingCycle.fromName(json['cycle'] as String?),
      nextDueDate: parsedDue ?? DateTime.now(),
      reminderDaysBefore: (json['reminderDaysBefore'] as num?)?.toInt() ?? 3,
      autoTrack: json['autoTrack'] as bool? ?? true,
      remindersEnabled: json['remindersEnabled'] as bool? ?? true,
      isActive: json['isActive'] as bool? ?? true,
      lastPaidDate: parsedPaid,
      note: json['note'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecurringBillModel &&
        other.id == id &&
        other.title == title &&
        other.amount == amount &&
        other.kind == kind &&
        other.category == category &&
        other.paymentMethod == paymentMethod &&
        other.cycle == cycle &&
        other.nextDueDate == nextDueDate &&
        other.reminderDaysBefore == reminderDaysBefore &&
        other.autoTrack == autoTrack &&
        other.remindersEnabled == remindersEnabled &&
        other.isActive == isActive &&
        other.lastPaidDate == lastPaidDate &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        amount,
        kind,
        category,
        paymentMethod,
        cycle,
        nextDueDate,
        reminderDaysBefore,
        autoTrack,
        remindersEnabled,
        isActive,
        lastPaidDate,
        note,
      );
}
