import 'package:flutter_test/flutter_test.dart';
import 'package:rose_note/core/utils/calendar_utils.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() {
  group('CalendarUtils', () {
    test('known leap years', () {
      // 1399 was leap in Jalali
      expect(Jalali(1399).isLeapYear(), isTrue);
      expect(CalendarUtils.isJalaliLeap(1399), isTrue);
    });

    test('jalali to gregorian round-trip sample', () {
      final j = Jalali(1403, 1, 1);
      final dt = j.toDateTime();
      final back = Jalali.fromDateTime(dt);
      expect(back.year, 1403);
      expect(back.month, 1);
      expect(back.day, 1);
    });

    test('format jalali non-empty', () {
      final s =
          CalendarUtils.formatJalali(DateTime(2024, 3, 20), withWeekday: true);
      expect(s.isNotEmpty, isTrue);
    });
  });
}
