class TaskItem {
  final String id;
  final String title;
  final String description;
  final int? dueAt;
  // Retained for v1 database compatibility; deliberately hidden from the UI.
  final int priority;
  final bool isDone;
  final String? noteId;
  final String? parentId;
  final String? recurrenceId;
  final int reminderBeforeMinutes;
  final bool reminderEnabled;
  final int? completedAt;
  final int createdAt;
  final int updatedAt;

  const TaskItem({required this.id, required this.title, this.description = '',
    this.dueAt, this.priority = 1, this.isDone = false, this.noteId,
    this.parentId, this.recurrenceId, this.reminderBeforeMinutes = 30,
    this.reminderEnabled = true, this.completedAt, required this.createdAt,
    required this.updatedAt});

  factory TaskItem.fromMap(Map<String, dynamic> map) => TaskItem(
    id: map['id'] as String, title: map['title'] as String,
    description: map['description'] as String? ?? '', dueAt: map['due_at'] as int?,
    priority: map['priority'] as int? ?? 1,
    isDone: (map['is_done'] as int? ?? 0) == 1, noteId: map['note_id'] as String?,
    parentId: map['parent_id'] as String?, recurrenceId: map['recurrence_id'] as String?,
    reminderBeforeMinutes: map['reminder_before_minutes'] as int? ?? 30,
    reminderEnabled: (map['reminder_enabled'] as int? ?? 1) == 1,
    completedAt: map['completed_at'] as int?, createdAt: map['created_at'] as int,
    updatedAt: map['updated_at'] as int);

  Map<String, dynamic> toMap() => {'id': id, 'title': title,
    'description': description, 'due_at': dueAt, 'priority': priority,
    'is_done': isDone ? 1 : 0, 'note_id': noteId, 'parent_id': parentId,
    'recurrence_id': recurrenceId, 'reminder_before_minutes': reminderBeforeMinutes,
    'reminder_enabled': reminderEnabled ? 1 : 0, 'completed_at': completedAt,
    'created_at': createdAt, 'updated_at': updatedAt};

  TaskItem copyWith({String? title, String? description, int? dueAt,
    bool clearDue = false, int? priority, bool? isDone, String? noteId,
    bool clearNote = false, String? parentId, bool clearParent = false,
    String? recurrenceId, bool clearRecurrence = false,
    int? reminderBeforeMinutes, bool? reminderEnabled, int? completedAt,
    bool clearCompletedAt = false, int? updatedAt}) => TaskItem(
      id: id, title: title ?? this.title, description: description ?? this.description,
      dueAt: clearDue ? null : (dueAt ?? this.dueAt), priority: priority ?? this.priority,
      isDone: isDone ?? this.isDone, noteId: clearNote ? null : (noteId ?? this.noteId),
      parentId: clearParent ? null : (parentId ?? this.parentId),
      recurrenceId: clearRecurrence ? null : (recurrenceId ?? this.recurrenceId),
      reminderBeforeMinutes: reminderBeforeMinutes ?? this.reminderBeforeMinutes,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt, updatedAt: updatedAt ?? this.updatedAt);
}
