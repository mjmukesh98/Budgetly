import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';

enum TransactionType { expense, income }

enum ExpenseCategory {
  food(
    label: AppStrings.catFood,
    icon: Icons.restaurant_rounded,
    color: AppColors.catFood,
    isIncomeDefault: false,
  ),
  transport(
    label: AppStrings.catTransport,
    icon: Icons.directions_car_rounded,
    color: AppColors.catTransport,
    isIncomeDefault: false,
  ),
  shopping(
    label: AppStrings.catShopping,
    icon: Icons.shopping_bag_rounded,
    color: AppColors.catShopping,
    isIncomeDefault: false,
  ),
  bills(
    label: AppStrings.catBills,
    icon: Icons.receipt_long_rounded,
    color: AppColors.catBills,
    isIncomeDefault: false,
  ),
  entertainment(
    label: AppStrings.catEntertainment,
    icon: Icons.movie_rounded,
    color: AppColors.catEntertainment,
    isIncomeDefault: false,
  ),
  health(
    label: AppStrings.catHealth,
    icon: Icons.favorite_rounded,
    color: AppColors.catHealth,
    isIncomeDefault: false,
  ),
  education(
    label: AppStrings.catEducation,
    icon: Icons.school_rounded,
    color: AppColors.catEducation,
    isIncomeDefault: false,
  ),
  salary(
    label: AppStrings.catSalary,
    icon: Icons.account_balance_wallet_rounded,
    color: AppColors.catSalary,
    isIncomeDefault: true,
  ),
  freelance(
    label: AppStrings.catFreelance,
    icon: Icons.laptop_mac_rounded,
    color: AppColors.catFreelance,
    isIncomeDefault: true,
  ),
  investment(
    label: AppStrings.catInvestment,
    icon: Icons.trending_up_rounded,
    color: AppColors.catInvestment,
    isIncomeDefault: true,
  ),
  other(
    label: AppStrings.catOther,
    icon: Icons.category_rounded,
    color: AppColors.catOther,
    isIncomeDefault: false,
  );

  const ExpenseCategory({
    required this.label,
    required this.icon,
    required this.color,
    required this.isIncomeDefault,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isIncomeDefault;

  static List<ExpenseCategory> forType(TransactionType type) {
    if (type == TransactionType.income) {
      return [salary, freelance, investment, other];
    }
    return [
      food,
      transport,
      shopping,
      bills,
      entertainment,
      health,
      education,
      other,
    ];
  }

  static ExpenseCategory fromName(String? value) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ExpenseCategory.other,
    );
  }
}
