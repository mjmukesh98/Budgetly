import 'package:flutter/services.dart';

import '../constants/app_strings.dart';

class InputValidators {
  InputValidators._();

  static final RegExp _emailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$",
  );

  static final RegExp _hasLetterRegex = RegExp(r'[A-Za-z]');
  static final RegExp _hasDigitRegex = RegExp(r'[0-9]');
  static final RegExp _whitespaceRegex = RegExp(r'\s');

  static bool isValidEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length > 254) return false;
    if (_whitespaceRegex.hasMatch(trimmed)) return false;
    return _emailRegex.hasMatch(trimmed);
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return AppStrings.errEmailRequired;
    }
    if (_whitespaceRegex.hasMatch(trimmed)) {
      return AppStrings.errEmailSpaces;
    }
    if (!isValidEmail(trimmed)) {
      return AppStrings.errEmailInvalid;
    }
    return null;
  }

  static bool hasMinLength(String value, [int min = 8]) => value.length >= min;
  static bool hasLetter(String value) => _hasLetterRegex.hasMatch(value);
  static bool hasDigit(String value) => _hasDigitRegex.hasMatch(value);
  static bool hasNoSpaces(String value) => !_whitespaceRegex.hasMatch(value);

  static double passwordStrength(String value) {
    if (value.isEmpty) return 0;
    var score = 0.0;
    if (value.length >= 8) score += 0.35;
    if (value.length >= 12) score += 0.2;
    if (hasLetter(value)) score += 0.2;
    if (hasDigit(value)) score += 0.15;
    if (RegExp(r'[^A-Za-z0-9\s]').hasMatch(value)) score += 0.1;
    return score.clamp(0.0, 1.0);
  }

  static String? validatePassword(
    String? value, {
    bool enforceStrongFormat = false,
  }) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return AppStrings.errPasswordRequired;
    }
    if (!hasNoSpaces(raw)) {
      return AppStrings.errPasswordSpaces;
    }
    if (raw.length > 128) {
      return AppStrings.errPasswordMaxLength;
    }
    final minLength = enforceStrongFormat ? 8 : 6;
    if (raw.length < minLength) {
      return AppStrings.errPasswordMinLength;
    }
    if (enforceStrongFormat) {
      if (!hasLetter(raw) || !hasDigit(raw)) {
        return AppStrings.errPasswordFormat;
      }
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return AppStrings.errConfirmPasswordRequired;
    }
    if (value != password) {
      return AppStrings.errPasswordsMismatch;
    }
    return null;
  }

  static String? validateAmount(
    String? value, {
    double maxAmount = 100000000,
    String emptyMessage = AppStrings.errAmountEmpty,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return emptyMessage;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return AppStrings.errAmountPositive;
    }
    if (parsed > maxAmount) {
      return AppStrings.errAmountMax;
    }
    return null;
  }

  static String? validateTitle(String? value) {
    final normalized = normalizeWhitespace(value ?? '');
    if (normalized.isEmpty) {
      return AppStrings.errTitleRequired;
    }
    if (normalized.length < 2) {
      return AppStrings.errTitleShort;
    }
    return null;
  }

  static String? validateFullName(String? value) {
    final normalized = normalizeWhitespace(value ?? '');
    if (normalized.isEmpty) {
      return AppStrings.errNameRequired;
    }
    if (normalized.length < 2) {
      return AppStrings.errNameTooShort;
    }
    if (normalized.length > 60) {
      return AppStrings.errNameTooLong;
    }
    return null;
  }

  static String normalizeWhitespace(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Formats numeric currency amounts cleanly with optional leading zero
/// auto-insertion (`.5` -> `0.5`) and bounded fractional digits.
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.decimalRange = 2});

  final int decimalRange;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    if (text.isEmpty) return newValue;

    if (text.startsWith('.')) {
      text = '0$text';
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }

    final pattern = decimalRange > 0
        ? RegExp('^\\d+(\\.\\d{0,$decimalRange})?\$')
        : RegExp(r'^\d+$');

    if (pattern.hasMatch(text)) {
      return newValue;
    }
    return oldValue;
  }
}

/// Prevents whitespace characters in email and password fields.
class NoWhitespaceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned = newValue.text.replaceAll(RegExp(r'\s+'), '');
    if (cleaned == newValue.text) return newValue;
    final offset = newValue.selection.baseOffset.clamp(0, cleaned.length);
    return TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
