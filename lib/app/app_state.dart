import 'package:flutter/material.dart';
import '../data/models/category.dart';
import '../data/models/note.dart';
import '../data/models/task_item.dart';
import '../data/models/task_recurrence.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/note_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/task_recurrence_repository.dart';
import '../core/services/reminder_service.dart';
import '../core/services/backup_service.dart';
import '../core/utils/persian_text.dart';

class AppState extends ChangeNotifier {
  final NoteRepository notesRepo;
  final CategoryRepository categoriesRepo;
  final TaskRepository tasksRepo;
  final SettingsRepository settingsRepo;
  final TaskRecurrenceRepository recurrencesRepo;

  AppState({
    NoteRepository? notesRepo,
    CategoryRepository? categoriesRepo,
    TaskRepository? tasksRepo,
    SettingsRepository? settingsRepo,
    TaskRecurrenceRepository? recurrencesRepo,
  })  : notesRepo = notesRepo ?? NoteRepository(),
        categoriesRepo = categoriesRepo ?? CategoryRepository(),
        tasksRepo = tasksRepo ?? TaskRepository(),
        settingsRepo = settingsRepo ?? SettingsRepository(),
        recurrencesRepo = recurrencesRepo ?? TaskRecurrenceRepository();

  List<Note> notes = [];
  List<Note> pinnedNotes = [];
  List<Note> archivedNotes = [];
  List<Note> trashNotes = [];
  List<Category> categories = [];
  List<TaskItem> tasks = [];
  List<TaskRecurrence> recurrences = [];
  Map<String, String> settings = {};

  bool loading = true;
  bool _remindersRestored = false;
  String? error;
  String searchQuery = '';
  List<Note> searchResults = [];
  List<TaskItem> searchTaskResults = [];
  String? selectedCategoryId; // null = all notes (virtual filter)
  bool selectionMode = false;
  final Set<String> selectedIds = {};

  ThemeMode get themeMode {
    switch (settings['theme_mode']) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Locale get locale {
    final code = settings['locale'] ?? 'fa';
    return Locale(code);
  }

  Color get primaryColor {
    final raw = settings['primary_color'] ?? '0xFFE91E63';
    return Color(int.tryParse(raw) ?? 0xFFE91E63);
  }

  String get noteView => settings['note_view'] ?? 'grid';
  String get noteSort => settings['note_sort'] ?? 'updated_desc';
  String get calendarType => settings['calendar_type'] ?? 'jalali';
  double get fontScale =>
      double.tryParse(settings['font_scale'] ?? '1.0') ?? 1.0;

  Future<void> init() async {
    _remindersRestored = false;
    loading = true;
    error = null;
    notifyListeners();
    try {
      settings = await settingsRepo.getAll();
      await notesRepo.purgeExpiredTrash(retentionDays: 30);
      await _maybeAutomaticBackup();
      await refreshAll();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _maybeAutomaticBackup() async {
    if (settings['auto_backup_enabled'] == 'false') return;
    final last = int.tryParse(settings['last_auto_backup'] ?? '0') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - last < const Duration(hours: 24).inMilliseconds) return;
    try {
      await BackupService().createBackup();
      await settingsRepo.set('last_auto_backup', '$now');
      settings['last_auto_backup'] = '$now';
    } catch (_) {
      // Automatic backup is best-effort; it must never block opening the app.
    }
  }

  Future<void> refreshAll() async {
    categories = await categoriesRepo.list();
    notes =
        await notesRepo.list(sort: noteSort, categoryId: selectedCategoryId);
    pinnedNotes = notes.where((n) => n.isPinned).toList();
    archivedNotes = await notesRepo.list(archived: true, sort: noteSort);
    trashNotes = await notesRepo.list(deleted: true, sort: noteSort);
    tasks = await tasksRepo.list();
    recurrences = await recurrencesRepo.list();
    if (!_remindersRestored) {
      _remindersRestored = true;
      for (final task in tasks.where((t) => !t.isDone && t.dueAt != null)) {
        await ReminderService.instance.scheduleTask(task);
      }
    }
    notifyListeners();
  }

  Future<void> setSetting(String key, String value) async {
    await settingsRepo.set(key, value);
    settings[key] = value;
    notifyListeners();
    if (key == 'note_sort' || key == 'note_view') {
      await refreshAll();
    }
  }

  void selectCategory(String? id) {
    selectedCategoryId = id;
    refreshAll();
  }

  Future<Note> createNote() async {
    final note = await notesRepo.create(categoryId: selectedCategoryId);
    await refreshAll();
    return note;
  }

  Future<void> updateNote(Note note) async {
    await notesRepo.update(note);
    await refreshAll();
  }

  Future<void> autosaveNote(Note note,
      {String? title, dynamic content, int? color}) async {
    await notesRepo.autosave(note,
        title: title, content: content, color: color);
    // Soft refresh without full reload for snappy typing
    final idx = notes.indexWhere((n) => n.id == note.id);
    if (idx >= 0) {
      final updated = await notesRepo.getById(note.id);
      if (updated != null) {
        notes[idx] = updated;
        notifyListeners();
      }
    }
  }

  Future<void> softDeleteNote(String id) async {
    await notesRepo.softDelete(id);
    selectedIds.remove(id);
    await refreshAll();
  }

  Future<void> restoreNote(String id) async {
    await notesRepo.restore(id);
    await refreshAll();
  }

  Future<void> permanentDeleteNote(String id) async {
    await notesRepo.permanentDelete(id);
    await refreshAll();
  }

  Future<void> emptyTrash() async {
    await notesRepo.emptyTrash();
    await refreshAll();
  }

  Future<void> togglePin(Note note) async {
    await notesRepo.setPinned(note.id, !note.isPinned);
    await refreshAll();
  }

  Future<void> toggleArchive(Note note) async {
    await notesRepo.setArchived(note.id, !note.isArchived);
    await refreshAll();
  }

  Future<void> setNoteColor(String id, int color) async {
    await notesRepo.setColor(id, color);
    await refreshAll();
  }

  Future<void> setNoteCategory(String id, String? categoryId) async {
    await notesRepo.setCategory(id, categoryId);
    await refreshAll();
  }

  Future<void> search(String q) async {
    searchQuery = q;
    if (q.trim().isEmpty) {
      searchResults = [];
      searchTaskResults = [];
      notifyListeners();
      return;
    }
    searchResults = await notesRepo.search(q);
    searchTaskResults = tasks.where((t) => PersianText.matches(t.title, q) || PersianText.matches(t.description, q)).toList();
    notifyListeners();
  }

  void toggleSelectionMode([bool? enabled]) {
    selectionMode = enabled ?? !selectionMode;
    if (!selectionMode) selectedIds.clear();
    notifyListeners();
  }

  void toggleSelected(String id) {
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
    } else {
      selectedIds.add(id);
    }
    notifyListeners();
  }

  Future<void> bulkDelete() async {
    await notesRepo.bulkSoftDelete(selectedIds.toList());
    selectedIds.clear();
    selectionMode = false;
    await refreshAll();
  }

  Future<void> bulkArchive() async {
    await notesRepo.bulkArchive(selectedIds.toList(), true);
    selectedIds.clear();
    selectionMode = false;
    await refreshAll();
  }

  Future<Category> addCategory(String name, {String color = '#E91E63'}) async {
    final c = await categoriesRepo.create(name, color: color);
    await refreshAll();
    return c;
  }

  Future<void> updateCategory(Category c) async {
    await categoriesRepo.update(c);
    await refreshAll();
  }

  Future<void> deleteCategory(String id) async {
    await categoriesRepo.delete(id);
    if (selectedCategoryId == id) selectedCategoryId = null;
    await refreshAll();
  }

  Future<void> addTask(String title, {int? dueAt, int priority = 1,
      String? noteId, String? parentId, String? recurrenceId,
      int reminderBeforeMinutes = 30, bool reminderEnabled = true}) async {
    final created = await tasksRepo.create(title: title, dueAt: dueAt, priority: priority,
      noteId: noteId, parentId: parentId, recurrenceId: recurrenceId,
      reminderBeforeMinutes: reminderBeforeMinutes, reminderEnabled: reminderEnabled);
    await ReminderService.instance.scheduleTask(created);
    await refreshAll();
  }

  Future<void> addSubtask(TaskItem parent, String title, {int? dueAt}) async {
    await addTask(title, dueAt: dueAt, noteId: parent.noteId, parentId: parent.id);
  }

  Future<void> addRecurrence({required String name, required String frequency,
      int intervalValue = 1, List<int> weekdays = const [], int? monthDay,
      required DateTime startAt, DateTime? endAt, int? maxOccurrences}) async {
    await recurrencesRepo.create(name: name, frequency: frequency,
      intervalValue: intervalValue, weekdays: weekdays, monthDay: monthDay,
      startAt: startAt, endAt: endAt, maxOccurrences: maxOccurrences);
    await refreshAll();
  }

  Future<void> updateRecurrence(TaskRecurrence recurrence) async {
    await recurrencesRepo.update(recurrence);
    await refreshAll();
  }

  Future<void> setRecurrenceActive(TaskRecurrence recurrence, bool active) async {
    await recurrencesRepo.setActive(recurrence.id, active);
    await refreshAll();
  }

  Future<void> deleteRecurrence(TaskRecurrence recurrence) async {
    await recurrencesRepo.delete(recurrence.id);
    await refreshAll();
  }

  Future<void> toggleTask(TaskItem task) async {
    final updated = await tasksRepo.toggleDone(task);
    if (updated.isDone) {
      await ReminderService.instance.cancelTask(updated.id);
      if (updated.recurrenceId != null) {
        final matches = recurrences.where((r) => r.id == updated.recurrenceId && r.isActive);
        if (matches.isNotEmpty) {
          final rule = matches.first;
          final base = DateTime.fromMillisecondsSinceEpoch(updated.dueAt ?? updated.completedAt ?? DateTime.now().millisecondsSinceEpoch);
          final next = rule.nextAfter(base);
          final existingCount = tasks.where((t) => t.recurrenceId == rule.id).length;
          final withinLimit = rule.maxOccurrences == null || existingCount < rule.maxOccurrences!;
          if (next != null && withinLimit) {
            final generated = await tasksRepo.create(title: updated.title, description: updated.description,
              dueAt: next.millisecondsSinceEpoch, noteId: updated.noteId, parentId: updated.parentId,
              recurrenceId: rule.id, reminderBeforeMinutes: updated.reminderBeforeMinutes,
              reminderEnabled: updated.reminderEnabled);
            await ReminderService.instance.scheduleTask(generated);
          }
        }
      }
    } else {
      await ReminderService.instance.scheduleTask(updated);
      if (updated.recurrenceId != null) {
        final future = tasks.where((t) => t.id != updated.id && t.recurrenceId == updated.recurrenceId && !t.isDone && t.dueAt != null && (updated.dueAt == null || t.dueAt! > updated.dueAt!)).toList();
        for (final item in future) { await ReminderService.instance.cancelTask(item.id); await tasksRepo.delete(item.id); }
      }
    }
    await refreshAll();
  }

  Future<void> deleteTask(String id) async {
    final descendants = tasks.where((t) => t.parentId == id).toList();
    for (final child in descendants) { await ReminderService.instance.cancelTask(child.id); }
    await ReminderService.instance.cancelTask(id);
    await tasksRepo.delete(id);
    await refreshAll();
  }
}
