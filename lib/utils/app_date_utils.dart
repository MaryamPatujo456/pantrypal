import 'package:intl/intl.dart';

/// Date helpers. Calendar-day maths uses UTC so daylight-saving shifts
/// never turn "1 day" into "0 days".
class AppDateUtils {
  AppDateUtils._();

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime today() => dateOnly(DateTime.now());

  /// Whole calendar days from [from] to [to] (negative if [to] is earlier).
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  static DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

  /// Monday of the week containing [d].
  static DateTime weekStart(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

  static String weekId(DateTime weekStart) => DateFormat('yyyy-MM-dd').format(weekStart);

  static String formatShort(DateTime d) => DateFormat('d MMM yyyy').format(d);
  static String formatDayMonth(DateTime d) => DateFormat('d MMM').format(d);
  static String formatFull(DateTime d) => DateFormat('EEEE, d MMMM').format(d);
  static String formatMonth(DateTime d) => DateFormat('MMM').format(d);
}
