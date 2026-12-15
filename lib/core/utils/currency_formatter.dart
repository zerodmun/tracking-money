import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _plainNumber = NumberFormat('#,##0', 'id_ID');

  /// Formats an integer Rupiah value, e.g., 150000 -> "Rp 150.000".
  static String formatIdr(int amount, {bool showSign = false}) {
    final absFormatted = _idrFormat.format(amount.abs());
    if (amount < 0) return '-$absFormatted';
    if (showSign && amount > 0) return '+$absFormatted';
    return absFormatted;
  }

  /// Compact IDR format for charts/summary badges (integer-safe).
  static String formatCompactIdr(int amount, {bool isEnglish = false}) {
    final abs = amount.abs();
    final prefix = amount < 0 ? '-Rp ' : 'Rp ';
    if (abs >= 1000000000) {
      final value = abs / 1000000000;
      final suffix = isEnglish ? 'B' : 'M';
      return '$prefix${value.toStringAsFixed(value >= 10 ? 1 : 2)} $suffix';
    }
    if (abs >= 1000000) {
      final value = abs / 1000000;
      final suffix = isEnglish ? 'M' : 'jt';
      return '$prefix${value.toStringAsFixed(value >= 10 ? 1 : 2)} $suffix';
    }
    if (abs >= 1000) {
      final value = abs / 1000;
      final suffix = isEnglish ? 'K' : 'rb';
      return '$prefix${value.toStringAsFixed(0)} $suffix';
    }
    return '$prefix${_plainNumber.format(abs)}';
  }

  /// Formats integer with thousand dots for form fields, e.g., 25000 -> "25.000".
  static String formatNumberInput(int amount) => _plainNumber.format(amount);

  /// Parses an IDR string from user input or spreadsheet cells into integer Rupiah.
  /// Returns null if invalid. Rejects NaN / non-numeric garbage.
  static int? parseIdrString(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final negative = trimmed.startsWith('-') ||
        (trimmed.startsWith('(') && trimmed.endsWith(')'));

    var cleaned = trimmed
        .replaceAll(RegExp(r'Rp\.?', caseSensitive: false), '')
        .replaceAll('IDR', '')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .replaceAll('-', '')
        .replaceAll('+', '')
        .replaceAll(' ', '')
        .trim();

    if (cleaned.isEmpty) return null;

    // Handle Indonesian format "1.250.000,00" or US format "1,250,000.00"
    if (cleaned.contains('.') && cleaned.contains(',')) {
      final lastDot = cleaned.lastIndexOf('.');
      final lastComma = cleaned.lastIndexOf(',');
      if (lastComma > lastDot) {
        // Indonesian: dots are thousands, comma is decimal
        cleaned = cleaned.substring(0, lastComma).replaceAll('.', '');
      } else {
        // US: commas are thousands, dot is decimal
        cleaned = cleaned.substring(0, lastDot).replaceAll(',', '');
      }
    } else if (cleaned.contains(',')) {
      final parts = cleaned.split(',');
      if (parts.length == 2 && parts[1].length <= 2) {
        // Decimal comma e.g. "50000,00"
        cleaned = parts[0];
      } else {
        // Thousand separator commas e.g. "1,250,000"
        cleaned = cleaned.replaceAll(',', '');
      }
    } else if (cleaned.contains('.')) {
      final parts = cleaned.split('.');
      if (parts.length == 2 && parts[1].length <= 2 && parts[0].isNotEmpty) {
        // Decimal dot e.g. "50000.0" from Excel numeric cell
        cleaned = parts[0];
      } else {
        // Thousand separator dots e.g. "150.000"
        cleaned = cleaned.replaceAll('.', '');
      }
    }

    if (!RegExp(r'^\d+$').hasMatch(cleaned)) return null;
    final parsed = int.tryParse(cleaned);
    if (parsed == null) return null;
    return negative ? -parsed : parsed;
  }
}
