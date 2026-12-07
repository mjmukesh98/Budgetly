import 'package:flutter/material.dart';

/// Centralized color palette for LedgerFlow (light, dark, brand, and category tokens).
class AppColors {
  AppColors._();

  // Brand & Theme Seed
  static const Color brandDeep = Color(0xFF0B2E3B);
  static const Color brandPrimary = Color(0xFF0F766E);
  static const Color brandSecondary = Color(0xFF14B8A6);
  static const Color brandAccentTeal = Color(0xFF0D9488);
  static const Color brandAccentMint = Color(0xFF6EE7B7);
  static const Color brandDarkBgEnd = Color(0xFF0F172A);

  // Base Neutral Palette
  static const Color pureWhite = Colors.white;

  // Light Surface Palette
  static const Color lightSurface = Color(0xFFF8FAFC);
  static const Color lightScaffoldBg = Color(0xFFF8FAFC);
  static const Color lightInputFill = Color(0xFFF1F5F9);
  static const Color lightCardBg = pureWhite;

  // Dark Surface Palette
  static const Color darkSurface = Color(0xFF0F172A);
  static const Color darkScaffoldBg = Color(0xFF0B1120);
  static const Color darkCardBg = Color(0xFF162032);
  static const Color darkInputFill = Color(0xFF1E293B);

  // Splash Screen Gradients
  static const List<Color> splashLightGradient = [
    Color(0xFFE6FFFA),
    Color(0xFFF8FAFC),
    Color(0xFFF0FDFA),
  ];

  static const List<Color> splashDarkGradient = [
    Color(0xFF071318),
    Color(0xFF0B2528),
    Color(0xFF0B1120),
  ];

  // Brand Logo Gradient
  static const List<Color> brandLogoGradient = [
    brandDeep,
    brandPrimary,
    brandSecondary,
  ];

  // Hero Balance Card Gradient
  static const List<Color> heroCardGradient = [
    brandPrimary,
    brandAccentTeal,
    brandDarkBgEnd,
  ];

  static const Color heroIncomeIconBg = Color(0xFF10B981);
  static const Color heroExpenseIconBg = Color(0xFFF43F5E);

  // Semantic Financial Colors (Light)
  static const Color incomeLight = Color(0xFF0E9F6E);
  static const Color incomeContainerLight = Color(0xFFD1FAE5);
  static const Color expenseLight = Color(0xFFE11D48);
  static const Color expenseContainerLight = Color(0xFFFFE4E6);
  static const Color warningLight = Color(0xFFD97706);
  static const Color warningContainerLight = Color(0xFFFEF3C7);
  static const Color surfaceSubtleLight = Color(0xFFF1F5F9);

  // Semantic Financial Colors (Dark)
  static const Color incomeDark = Color(0xFF34D399);
  static const Color incomeContainerDark = Color(0xFF064E3B);
  static const Color expenseDark = Color(0xFFFB7185);
  static const Color expenseContainerDark = Color(0xFF4C0519);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color warningContainerDark = Color(0xFF451A03);
  static const Color surfaceSubtleDark = Color(0xFF1E293B);

  // Category Accent Colors
  static const Color catFood = Color(0xFFF97316);
  static const Color catTransport = Color(0xFF0EA5E9);
  static const Color catShopping = Color(0xFFEC4899);
  static const Color catBills = Color(0xFF6366F1);
  static const Color catEntertainment = Color(0xFFA855F7);
  static const Color catHealth = Color(0xFFEF4444);
  static const Color catEducation = Color(0xFF14B8A6);
  static const Color catSalary = Color(0xFF10B981);
  static const Color catFreelance = Color(0xFF06B6D4);
  static const Color catInvestment = Color(0xFF84CC16);
  static const Color catOther = Color(0xFF64748B);
}
