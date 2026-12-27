import 'dart:convert';

class TaskRecurrence {
  final String id;
  final String name;
  final String frequency; // daily, weekly, monthly, custom
  final int intervalValue;
  final List<int> weekdays; // DateTime weekday: Monday=1 ... Sunday=7
  final int? monthDay;
  final int startAt;
  final int? endAt;
  final int? maxOccurrences;
  final bool isActive;
  final int createdAt;
  final int updatedAt;

  const TaskRecurrence({required this.id, required this.name, required this.frequency,
    this.intervalValue = 1, this.weekdays = const [], this.monthDay, required this.startAt,
    this.endAt, this.maxOccurrences, this.isActive = true, required this.createdAt,
    required this.updatedAt});

  factory TaskRecurrence.fromMap(Map<String, dynamic> m) => TaskRecurrence(
    id: m['id'] as String, name: m['name'] as String, frequency: m['frequency'] as String,
    intervalValue: m['interval_value'] as int? ?? 1,
    weekdays: (jsonDecode(m['weekdays_json'] as String? ?? '[]') as List).whereType<num>().map((e) => e.toInt()).toList(),
    monthDay: m['month_day'] as int?, startAt: m['start_at'] as int, endAt: m['end_at'] as int?,
    maxOccurrences: m['max_occurrences'] as int?, isActive: (m['is_active'] as int? ?? 1) == 1,
    createdAt: m['created_at'] as int, updatedAt: m['updated_at'] as int);

  DateTime? nextAfter(DateTime current) {
    final start = DateTime.fromMillisecondsSinceEpoch(startAt);
    if (endAt != null && current.millisecondsSinceEpoch >= endAt!) return null;
    DateTime candidate;
    if (frequency == 'monthly') {
      var y = current.year, m = current.month + intervalValue;
      y += (m - 1) ~/ 12; m = ((m - 1) % 12) + 1;
      final day = (monthDay ?? start.day).clamp(1, DateTime(y, m + 1, 0).day).toInt();
      candidate = DateTime(y, m, day, current.hour, current.minute);
    } else if (frequency == 'weekly') {
      final allowed = weekdays.isEmpty ? [current.weekday] : weekdays;
      final currentWeek = DateTime(current.year, current.month, current.day).subtract(Duration(days: current.weekday - 1));
      candidate = DateTime(current.year, current.month, current.day + 1, current.hour, current.minute);
      for (var i = 0; i < 7 * intervalValue * 3; i++) {
        final candidateWeek = DateTime(candidate.year, candidate.month, candidate.day).subtract(Duration(days: candidate.weekday - 1));
        final weekDelta = candidateWeek.difference(currentWeek).inDays ~/ 7;
        if (allowed.contains(candidate.weekday) && weekDelta % intervalValue == 0) break;
        candidate = candidate.add(const Duration(days: 1));
      }
    } else {
      candidate = current.add(Duration(days: intervalValue));
    }
    if (candidate.isBefore(start)) candidate = start;
    if (endAt != null && candidate.millisecondsSinceEpoch > endAt!) return null;
    return candidate;
  }

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'frequency': frequency,
    'interval_value': intervalValue, 'weekdays_json': jsonEncode(weekdays), 'month_day': monthDay,
    'start_at': startAt, 'end_at': endAt, 'max_occurrences': maxOccurrences,
    'is_active': isActive ? 1 : 0, 'created_at': createdAt, 'updated_at': updatedAt};
}
