import 'package:flutter/material.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.currencyCode = 'USD',
    this.monthlyBudgetGoal = 2500.0,
  });

  final ThemeMode themeMode;
  final String currencyCode;
  final double monthlyBudgetGoal;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? currencyCode,
    double? monthlyBudgetGoal,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      currencyCode: currencyCode ?? this.currencyCode,
      monthlyBudgetGoal: monthlyBudgetGoal ?? this.monthlyBudgetGoal,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'currencyCode': currencyCode,
      'monthlyBudgetGoal': monthlyBudgetGoal,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeStr = json['themeMode'] as String?;
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => ThemeMode.system,
    );

    return AppSettings(
      themeMode: themeMode,
      currencyCode: json['currencyCode'] as String? ?? 'USD',
      monthlyBudgetGoal:
          (json['monthlyBudgetGoal'] as num?)?.toDouble() ?? 2500.0,
    );
  }
}
