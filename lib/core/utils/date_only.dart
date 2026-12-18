/// Utilidades para tratar fechas sin hora en modelos y SQLite.
abstract final class DateOnly {
  static DateTime normalize(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime weekStart(DateTime date) {
    final normalized = normalize(date);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  static String encode(DateTime date) {
    final value = normalize(date);
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }

  static DateTime decode(String value) => normalize(DateTime.parse(value));
}
