import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../models/task_recurrence.dart';

class TaskRecurrenceRepository {
  final DatabaseHelper _helper;
  final _uuid = const Uuid();
  TaskRecurrenceRepository({DatabaseHelper? helper}) : _helper = helper ?? DatabaseHelper.instance;

  Future<List<TaskRecurrence>> list({bool activeOnly = false}) async {
    final db = await _helper.database;
    final rows = await db.query('task_recurrences', where: activeOnly ? 'is_active = 1' : null, orderBy: 'name COLLATE NOCASE');
    return rows.map(TaskRecurrence.fromMap).toList();
  }

  Future<TaskRecurrence> create({required String name, required String frequency,
    int intervalValue = 1, List<int> weekdays = const [], int? monthDay,
    required DateTime startAt, DateTime? endAt, int? maxOccurrences}) async {
    if (name.trim().isEmpty) throw ArgumentError('نام الگو الزامی است');
    if (intervalValue < 1) throw ArgumentError('فاصله تکرار باید حداقل یک باشد');
    if (maxOccurrences != null && maxOccurrences < 1) throw ArgumentError('حداکثر دفعات باید حداقل یک باشد');
    if (frequency == 'weekly' && weekdays.isEmpty) throw ArgumentError('برای تکرار هفتگی حداقل یک روز انتخاب کنید');
    final db = await _helper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = TaskRecurrence(id: _uuid.v4(), name: name.trim(), frequency: frequency,
      intervalValue: intervalValue, weekdays: weekdays, monthDay: monthDay,
      startAt: startAt.millisecondsSinceEpoch, endAt: endAt?.millisecondsSinceEpoch,
      maxOccurrences: maxOccurrences, createdAt: now, updatedAt: now);
    await db.insert('task_recurrences', item.toMap());
    return item;
  }

  Future<void> update(TaskRecurrence item) async {
    final db = await _helper.database;
    final updated = TaskRecurrence(id: item.id, name: item.name, frequency: item.frequency,
      intervalValue: item.intervalValue, weekdays: item.weekdays, monthDay: item.monthDay,
      startAt: item.startAt, endAt: item.endAt, maxOccurrences: item.maxOccurrences,
      isActive: item.isActive, createdAt: item.createdAt,
      updatedAt: DateTime.now().millisecondsSinceEpoch);
    await db.update('task_recurrences', updated.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> setActive(String id, bool active) async {
    final db = await _helper.database;
    await db.update('task_recurrences', {'is_active': active ? 1 : 0,
      'updated_at': DateTime.now().millisecondsSinceEpoch}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(String id) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.update('tasks', {'recurrence_id': null}, where: 'recurrence_id = ?', whereArgs: [id]);
      await txn.delete('task_recurrences', where: 'id = ?', whereArgs: [id]);
    });
  }
}
