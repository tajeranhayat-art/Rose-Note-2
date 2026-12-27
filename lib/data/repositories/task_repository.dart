import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../models/task_item.dart';

class TaskRepository {
  final DatabaseHelper _dbHelper;
  final _uuid = const Uuid();
  TaskRepository({DatabaseHelper? dbHelper}) : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<TaskItem>> list({bool? done, String? noteId}) async {
    final db = await _dbHelper.database;
    final clauses = <String>[];
    final args = <Object?>[];
    if (done != null) { clauses.add('is_done = ?'); args.add(done ? 1 : 0); }
    if (noteId != null) { clauses.add('note_id = ?'); args.add(noteId); }
    final rows = await db.query('tasks', where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'is_done ASC, CASE WHEN due_at IS NULL THEN 1 ELSE 0 END, due_at ASC, created_at DESC');
    return rows.map(TaskItem.fromMap).toList();
  }

  Future<TaskItem> create({required String title, String description = '', int? dueAt,
    int priority = 1, String? noteId, String? parentId, String? recurrenceId,
    int reminderBeforeMinutes = 30, bool reminderEnabled = true}) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final task = TaskItem(id: _uuid.v4(), title: title.trim(), description: description,
      dueAt: dueAt, priority: priority, noteId: noteId, parentId: parentId,
      recurrenceId: recurrenceId, reminderBeforeMinutes: reminderBeforeMinutes,
      reminderEnabled: reminderEnabled, createdAt: now, updatedAt: now);
    await db.insert('tasks', task.toMap());
    return task;
  }

  Future<TaskItem> update(TaskItem task) async {
    final db = await _dbHelper.database;
    final updated = task.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch);
    await db.update('tasks', updated.toMap(), where: 'id = ?', whereArgs: [task.id]);
    return updated;
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('tasks', where: 'parent_id = ?', whereArgs: [id]);
      await txn.delete('tasks', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<TaskItem> toggleDone(TaskItem task) async => update(task.copyWith(
    isDone: !task.isDone,
    completedAt: task.isDone ? null : DateTime.now().millisecondsSinceEpoch,
    clearCompletedAt: task.isDone));

  Future<List<TaskItem>> subtasks(String parentId) async {
    final db = await _dbHelper.database;
    final rows = await db.query('tasks', where: 'parent_id = ?', whereArgs: [parentId], orderBy: 'created_at ASC');
    return rows.map(TaskItem.fromMap).toList();
  }
}
