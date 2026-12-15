import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static String formatFull(DateTime date, {String locale = 'id_ID'}) =>
      DateFormat('dd MMMM yyyy', locale).format(date);
  static String formatShort(DateTime date, {String locale = 'id_ID'}) =>
      DateFormat('dd MMM yyyy', locale).format(date);
  static String formatDayMonth(DateTime date, {String locale = 'id_ID'}) =>
      DateFormat('dd MMM', locale).format(date);
  static String formatMonthYear(DateTime date, {String locale = 'id_ID'}) =>
      DateFormat('MMMM yyyy', locale).format(date);
  static String formatWeekdayShort(DateTime date, {String locale = 'id_ID'}) =>
      DateFormat('EEE', locale).format(date);

  /// Start of local day: 00:00:00.000
  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// End of local day: 23:59:59.999
  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  /// Monday 00:00:00.000 of the week containing [date] (Monday-to-Sunday rule).
  static DateTime startOfWeekMonday(DateTime date) {
    final normalized = startOfDay(date);
    final diffFromMonday = normalized.weekday - DateTime.monday;
    return normalized.subtract(Duration(days: diffFromMonday));
  }

  /// Sunday 23:59:59.999 of the week containing [date] (Monday-to-Sunday rule).
  static DateTime endOfWeekSunday(DateTime date) {
    final monday = startOfWeekMonday(date);
    return endOfDay(monday.add(const Duration(days: 6)));
  }

  /// First day of month at 00:00:00.000
  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  /// Last day of month at 23:59:59.999
  static DateTime endOfMonth(DateTime date) =>
      endOfDay(DateTime(date.year, date.month + 1, 0));

  /// First day of year at 00:00:00.000
  static DateTime startOfYear(DateTime date) => DateTime(date.year, 1, 1);

  /// Last day of year at 23:59:59.999
  static DateTime endOfYear(DateTime date) => endOfDay(DateTime(date.year, 12, 31));

  /// Parses flexible spreadsheet date strings and Excel serial numbers.
  static DateTime? parseFlexibleDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Excel serial date (e.g., 45678 or 45678.5)
    final numeric = double.tryParse(trimmed);
    if (numeric != null && numeric >= 25569 && numeric <= 73050) {
      // Excel epoch is 1899-12-30 (accounting for 1900 leap year bug)
      final days = numeric.floor();
      final excelEpoch = DateTime(1899, 12, 30);
      return startOfDay(excelEpoch.add(Duration(days: days)));
    }

    // ISO-8601 (yyyy-MM-dd or yyyy-MM-ddTHH:mm:ss)
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) {
      return DateTime(iso.year, iso.month, iso.day);
    }

    // Common Indonesian & Google Sheets date patterns
    final patterns = [
      'dd/MM/yyyy',
      'd/M/yyyy',
      'dd-MM-yyyy',
      'd-M-yyyy',
      'yyyy/MM/dd',
      'dd MMMM yyyy',
      'd MMMM yyyy',
      'dd MMM yyyy',
      'd MMM yyyy',
      'MM/dd/yyyy',
    ];

    for (final pattern in patterns) {
      for (final locale in ['id_ID', 'en_US']) {
        try {
          final dt = DateFormat(pattern, locale).parseStrict(trimmed);
          if (dt.year >= 1970 && dt.year <= 2100) {
            return DateTime(dt.year, dt.month, dt.day);
          }
        } catch (_) {}
      }
    }
    return null;
  }
}
