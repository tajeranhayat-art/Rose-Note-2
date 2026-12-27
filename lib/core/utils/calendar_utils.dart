import 'package:shamsi_date/shamsi_date.dart';

class CalendarUtils {
  static bool isJalaliLeap(int jalaliYear) {
    return Jalali(jalaliYear).isLeapYear();
  }

  static Jalali toJalali(DateTime dt) => Jalali.fromDateTime(dt);

  static DateTime toGregorian(Jalali j) => j.toDateTime();

  static String formatJalali(DateTime dt, {bool withWeekday = false}) {
    final j = Jalali.fromDateTime(dt);
    final base =
        '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
    if (!withWeekday) return base;
    const days = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنجشنبه',
      'جمعه'
    ];
    return '${days[j.weekDay - 1]} $base';
  }

  static String formatGregorian(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  /// Convert Jalali y/m/d to Gregorian DateTime at local midnight.
  static DateTime jalaliToDateTime(int y, int m, int d) {
    return Jalali(y, m, d).toDateTime();
  }
}
