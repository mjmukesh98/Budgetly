import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static const Map<String, String> currencySymbols = {
    'USD': '\$',
    'INR': '₹',
    'EUR': '€',
    'GBP': '£',
  };

  static String symbolFor(String currencyCode) =>
      currencySymbols[currencyCode] ?? '\$';

  static String currency(
    double amount, {
    String currencyCode = 'USD',
    bool showPlusSign = false,
    bool compact = false,
  }) {
    final symbol = symbolFor(currencyCode);
    final absAmount = amount.abs();
    final locale = currencyCode == 'INR' ? 'en_IN' : 'en_US';

    final formatted = compact
        ? NumberFormat.compactCurrency(
            locale: locale,
            symbol: symbol,
            decimalDigits: absAmount >= 1000 ? 1 : 0,
          ).format(absAmount)
        : NumberFormat.currency(
            locale: locale,
            symbol: symbol,
            decimalDigits: absAmount % 1 == 0 ? 0 : 2,
          ).format(absAmount);

    if (amount < 0) return '-$formatted';
    if (showPlusSign && amount > 0) return '+$formatted';
    return formatted;
  }

  static String monthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

  static String shortMonth(DateTime date) => DateFormat('MMM').format(date);

  static String friendlyDate(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = today.difference(target).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    if (difference == -1) return 'Tomorrow';
    if (date.year == reference.year) {
      return DateFormat('EEE, MMM d').format(date);
    }
    return DateFormat('MMM d, yyyy').format(date);
  }

  static String fullDateTime(DateTime date) =>
      DateFormat('EEEE, MMM d, yyyy').format(date);
}
