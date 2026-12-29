import 'package:intl/intl.dart';

/// Utilities for converting between integer minor units (cents) and
/// display-ready currency strings without floating-point rounding drift.
abstract final class CurrencyFormatter {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  static final NumberFormat _compactCurrency = NumberFormat.compactCurrency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 1,
  );

  /// Formats integer [cents] into a standard currency string (e.g. `$1,234.50`).
  static String formatCents(int cents, {bool showSign = false}) {
    final amount = cents / 100.0;
    if (showSign && cents > 0) {
      return '+${_currency.format(amount)}';
    }
    return _currency.format(amount);
  }

  /// Formats integer [cents] compactly for chart axes (e.g. `$1.2K`).
  static String formatCompactCents(int cents) {
    if (cents.abs() < 100000) {
      // Under $1,000, show whole dollars like $250 or $0.
      final dollars = (cents / 100.0).round();
      return dollars < 0 ? '-\$$dollars'.replaceFirst('--', '-') : '\$$dollars';
    }
    return _compactCurrency.format(cents / 100.0);
  }

  /// Parses a user-entered monetary string (e.g. `42.5`, `1,200.99`, `$15`)
  /// into integer cents. Returns `null` if invalid or negative.
  static int? parseToCents(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[$,\s]'), '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || !value.isFinite || value < 0) return null;
    return (value * 100).round();
  }

  /// Formats integer [cents] as a plain decimal string (e.g. `42.50`) for
  /// text fields and CSV columns.
  static String toPlainDecimal(int cents) {
    return (cents / 100.0).toStringAsFixed(2);
  }
}
