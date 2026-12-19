/// Shared date helpers — all calendar/heatmap logic uses device local time.
class XLockDateUtils {
  static String formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  static DateTime startOfDay(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Monday of the week containing [date].
  static DateTime mondayOfWeek(DateTime date) {
    return startOfDay(date).subtract(Duration(days: date.weekday - DateTime.monday));
  }

  static const List<String> weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  static String letterForWeekday(int weekday) => weekdayLetters[weekday - 1];

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
