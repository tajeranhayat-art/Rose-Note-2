import 'package:flutter_test/flutter_test.dart';
import 'package:rose_note/data/models/task_recurrence.dart';

void main() {
  group('TaskRecurrence', () {
    final start = DateTime(2026, 12, 1, 9);
    TaskRecurrence make(String frequency, {int interval = 1, List<int> weekdays = const [], int? monthDay}) => TaskRecurrence(
      id: 'r', name: 'Test', frequency: frequency, intervalValue: interval,
      weekdays: weekdays, monthDay: monthDay, startAt: start.millisecondsSinceEpoch,
      createdAt: 0, updatedAt: 0);

    test('daily recurrence advances by configured interval', () {
      final next = make('daily', interval: 3).nextAfter(start)!;
      expect(next, DateTime(2026, 12, 4, 9));
    });

    test('weekly recurrence selects configured weekday', () {
      final next = make('weekly', weekdays: [DateTime.friday]).nextAfter(DateTime(2026, 12, 1, 9))!;
      expect(next.weekday, DateTime.friday);
      expect(next.isAfter(DateTime(2026, 12, 1)), isTrue);
    });

    test('monthly recurrence clamps invalid month day', () {
      final next = make('monthly', monthDay: 31).nextAfter(DateTime(2026, 2, 1, 9))!;
      expect(next, DateTime(2026, 3, 31, 9));
    });
  });
}
