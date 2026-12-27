
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/app_state.dart';
import '../../data/models/task_item.dart';
import '../../data/models/task_recurrence.dart';
import '../notes/presentation/editor_screen.dart';
import '../../core/utils/calendar_utils.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fa = state.locale.languageCode == 'fa';
    final now = DateTime.now();

    final startToday =
        DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final endToday =
        DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;

    final open = state.tasks
        .where((t) => !t.isDone && t.parentId == null)
        .toList();

    final today = open
        .where((t) =>
            t.dueAt != null &&
            t.dueAt! >= startToday &&
            t.dueAt! < endToday)
        .toList();

    final overdue = open
        .where((t) => t.dueAt != null && t.dueAt! < startToday)
        .toList();

    final upcoming = open
        .where((t) => t.dueAt == null || t.dueAt! >= endToday)
        .toList();

    final done = state.tasks
        .where((t) => t.isDone && t.parentId == null)
        .toList();

    return Directionality(
      textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(fa ? 'مدیریت وظایف' : 'Task manager'),
          actions: [
            IconButton(
              tooltip: fa ? 'الگوهای تکرار' : 'Recurrence patterns',
              icon: const Icon(Icons.repeat_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RecurrenceScreen(),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _addTask(context, state, fa),
          icon: const Icon(Icons.add),
          label: Text(fa ? 'وظیفه جدید' : 'New task'),
        ),
        body: state.tasks.isEmpty
            ? _empty(fa)
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  _summary(
                    state,
                    fa,
                    today.length,
                    overdue.length,
                    upcoming.length,
                  ),
                  if (overdue.isNotEmpty)
                    _group(
                      context,
                      fa ? 'عقب‌افتاده' : 'Overdue',
                      overdue,
                      state,
                      fa,
                      Colors.red,
                    ),
                  if (today.isNotEmpty)
                    _group(
                      context,
                      fa ? 'امروز' : 'Today',
                      today,
                      state,
                      fa,
                      Theme.of(context).colorScheme.primary,
                    ),
                  if (upcoming.isNotEmpty)
                    _group(
                      context,
                      fa ? 'آینده و بدون تاریخ' : 'Upcoming & unscheduled',
                      upcoming,
                      state,
                      fa,
                      Colors.blue,
                    ),
                  if (done.isNotEmpty)
                    _group(
                      context,
                      fa ? 'انجام‌شده' : 'Completed',
                      done,
                      state,
                      fa,
                      Colors.green,
                    ),
                ],
              ),
      ),
    );
  }

  Widget _empty(bool fa) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.task_alt_rounded, size: 64),
            const SizedBox(height: 12),
            Text(fa ? 'هنوز وظیفه‌ای ثبت نشده است' : 'No tasks yet'),
            const SizedBox(height: 6),
            Text(
              fa
                  ? 'کارهای مهمت را اینجا برنامه‌ریزی کن'
                  : 'Plan your work here',
            ),
          ],
        ),
      );

  Widget _summary(
    AppState state,
    bool fa,
    int today,
    int overdue,
    int upcoming,
  ) {
    final completed = state.tasks.where((t) => t.isDone).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fa ? 'نمای کلی' : 'Overview',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _metric(fa ? 'امروز' : 'Today', today.toString()),
                _metric(fa ? 'عقب‌افتاده' : 'Overdue', overdue.toString()),
                _metric(fa ? 'آینده' : 'Upcoming', upcoming.toString()),
                _metric(fa ? 'انجام‌شده' : 'Done', completed.toString()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

  Widget _group(
    BuildContext context,
    String title,
    List<TaskItem> items,
    AppState state,
    bool isFa,
    Color accent,
  ) =>
      Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${items.length}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...items.map(
              (task) => _taskTile(context, task, state, isFa),
            ),
          ],
        ),
      );

  Widget _taskTile(
    BuildContext context,
    TaskItem task,
    AppState state,
    bool fa,
  ) {
    final children =
        state.tasks.where((t) => t.parentId == task.id).toList();

    final due = task.dueAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(task.dueAt!);

    return Card(
      margin: const EdgeInsets.only(bottom: 7),
      child: Column(
        children: [
          ListTile(
            contentPadding:
                const EdgeInsetsDirectional.only(start: 8, end: 8),
            leading: Checkbox(
              value: task.isDone,
              onChanged: (_) => state.toggleTask(task),
            ),
            title: Text(
              task.title,
              style: TextStyle(
                decoration:
                    task.isDone ? TextDecoration.lineThrough : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: due == null
                ? null
                : Text(
                    state.calendarType == 'jalali'
                        ? CalendarUtils.formatJalali(
                            due,
                            withWeekday: true,
                          )
                        : CalendarUtils.formatGregorian(due),
                    style: const TextStyle(fontSize: 12),
                  ),
            trailing: PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'sub') {
                  _addTask(context, state, fa, parent: task);
                }
                if (v == 'delete') {
                  state.deleteTask(task.id);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'sub',
                  child: Text(
                    fa ? 'افزودن زیر‌وظیفه' : 'Add subtask',
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(fa ? 'حذف وظیفه' : 'Delete task'),
                ),
              ],
            ),
          ),
          if (children.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 52,
                end: 12,
                bottom: 8,
              ),
              child: Column(
                children: children
                    .map(
                      (sub) => Row(
                        children: [
                          Checkbox(
                            value: sub.isDone,
                            visualDensity: VisualDensity.compact,
                            onChanged: (_) => state.toggleTask(sub),
                          ),
                          Expanded(
                            child: Text(
                              sub.title,
                              style: TextStyle(
                                fontSize: 13,
                                decoration: sub.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addTask(
    BuildContext context,
    AppState state,
    bool fa, {
    TaskItem? parent,
  }) async {
    final title = TextEditingController();
    DateTime? due;
    int before = 30;
    bool reminder = true;
    String recurrenceId = '';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(
            parent == null
                ? (fa ? 'وظیفه جدید' : 'New task')
                : (fa ? 'زیر‌وظیفه جدید' : 'New subtask'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: fa ? 'عنوان وظیفه' : 'Task title',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: due ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );

                    if (d != null) {
                      final t = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(
                          due ?? DateTime.now(),
                        ),
                      );

                      set(
                        () => due = DateTime(
                          d.year,
                          d.month,
                          d.day,
                          t?.hour ?? 9,
                          t?.minute ?? 0,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    due == null
                        ? (fa ? 'تعیین تاریخ و ساعت' : 'Set date & time')
                        : '${due!.year}/${due!.month}/${due!.day} '
                            '${due!.hour.toString().padLeft(2, '0')}:'
                            '${due!.minute.toString().padLeft(2, '0')}',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    fa ? 'اعلان فعال باشد' : 'Enable reminders',
                  ),
                  value: reminder,
                  onChanged: (v) => set(() => reminder = v),
                ),
                if (reminder)
                  DropdownButtonFormField<int>(
                    value: before,
                    decoration: InputDecoration(
                      labelText: fa
                          ? 'یادآوری قبل از موعد'
                          : 'Reminder before due',
                    ),
                    items: [5, 10, 15, 30, 60, 120, 1440]
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text(
                              v == 1440
                                  ? (fa ? 'یک روز قبل' : '1 day before')
                                  : '$v ${fa ? 'دقیقه قبل' : 'minutes before'}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => set(() => before = v ?? 30),
                  ),
                if (parent == null &&
                    state.recurrences.any((r) => r.isActive))
                  DropdownButtonFormField<String>(
                    value: recurrenceId,
                    decoration: InputDecoration(
                      labelText: fa ? 'الگوی تکرار' : 'Repeat pattern',
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(fa ? 'بدون تکرار' : 'No recurrence'),
                      ),
                      ...state.recurrences
                          .where((r) => r.isActive)
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text(r.name),
                            ),
                          ),
                    ],
                    onChanged: (v) => set(() => recurrenceId = v ?? ''),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(fa ? 'انصراف' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(fa ? 'ذخیره' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && title.text.trim().isNotEmpty) {
      await state.addTask(
        title.text.trim(),
        dueAt: due?.millisecondsSinceEpoch,
        parentId: parent?.id,
        noteId: parent?.noteId,
        reminderEnabled: reminder,
        reminderBeforeMinutes: before,
        recurrenceId: recurrenceId.isEmpty ? null : recurrenceId,
      );
    }

    title.dispose();
  }
}

class RecurrenceScreen extends StatelessWidget {
  const RecurrenceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fa = state.locale.languageCode == 'fa';

    return Directionality(
      textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(fa ? 'الگوهای تکرار' : 'Recurrence patterns'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _create(context, state, fa),
          icon: const Icon(Icons.add),
          label: Text(fa ? 'الگوی جدید' : 'New pattern'),
        ),
        body: state.recurrences.isEmpty
            ? Center(
                child: Text(
                  fa
                      ? 'هنوز الگویی نساخته‌اید'
                      : 'No patterns created',
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(12),
                children: state.recurrences
                    .map((r) => _tile(context, state, r, fa))
                    .toList(),
              ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    AppState state,
    TaskRecurrence r,
    bool fa,
  ) =>
      Card(
        child: ListTile(
          leading: Switch(
            value: r.isActive,
            onChanged: (v) => state.setRecurrenceActive(r, v),
          ),
          title: Text(r.name),
          subtitle: Text(
            '${_frequency(r.frequency, fa)} • '
            '${fa ? 'هر' : 'Every'} ${r.intervalValue} '
            '${fa ? 'دوره' : 'interval(s)'}',
          ),
          onTap: () => _edit(context, state, r, fa),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => state.deleteRecurrence(r),
          ),
        ),
      );

  Future<void> _edit(
    BuildContext context,
    AppState state,
    TaskRecurrence old,
    bool fa,
  ) async {
    final name = TextEditingController(text: old.name);
    final maxCtrl = TextEditingController(
      text: old.maxOccurrences?.toString() ?? '',
    );

    String frequency = old.frequency;
    int interval = old.intervalValue;
    final weekdays = old.weekdays.toSet();

    DateTime? endAt = old.endAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(old.endAt!);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(fa ? 'ویرایش الگوی تکرار' : 'Edit recurrence'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: fa ? 'نام الگو' : 'Pattern name',
                ),
              ),
              DropdownButtonFormField<String>(
                value: frequency,
                decoration: InputDecoration(
                  labelText: fa ? 'نوع تکرار' : 'Frequency',
                ),
                items: [
                  DropdownMenuItem(
                    value: 'daily',
                    child: Text(fa ? 'روزانه' : 'Daily'),
                  ),
                  DropdownMenuItem(
                    value: 'weekly',
                    child: Text(fa ? 'هفتگی' : 'Weekly'),
                  ),
                  DropdownMenuItem(
                    value: 'monthly',
                    child: Text(fa ? 'ماهانه' : 'Monthly'),
                  ),
                  DropdownMenuItem(
                    value: 'custom',
                    child: Text(fa ? 'اختصاصی' : 'Custom'),
                  ),
                ],
                onChanged: (v) => set(() => frequency = v ?? 'daily'),
              ),
              DropdownButtonFormField<int>(
                value: interval,
                decoration: InputDecoration(
                  labelText: fa ? 'فاصله تکرار' : 'Repeat interval',
                ),
                items: List.generate(12, (i) => i + 1)
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text('$v'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => set(() => interval = v ?? 1),
              ),
              if (frequency == 'weekly') ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(fa ? 'روزهای هفته' : 'Days of week'),
                ),
                Wrap(
                  spacing: 4,
                  children: [1, 2, 3, 4, 5, 6, 7]
                      .map(
                        (day) => FilterChip(
                          label: Text(
                            fa
                                ? ['', 'د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'][day]
                                : ['', 'M', 'T', 'W', 'T', 'F', 'S', 'S'][day],
                          ),
                          selected: weekdays.contains(day),
                          onSelected: (v) => set(() {
                            if (v) {
                              weekdays.add(day);
                            } else {
                              weekdays.remove(day);
                            }
                          }),
                        ),
                      )
                      .toList(),
                ),
              ],
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: endAt != null &&
                            endAt!.isAfter(DateTime.now())
                        ? endAt!
                        : DateTime.now().add(const Duration(days: 90)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );

                  if (d != null) {
                    set(
                      () => endAt = DateTime(
                        d.year,
                        d.month,
                        d.day,
                        23,
                        59,
                        59,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.event_available),
                label: Text(
                  endAt == null
                      ? (fa ? 'بدون تاریخ پایان' : 'No end date')
                      : '${endAt!.year}/${endAt!.month}/${endAt!.day}',
                ),
              ),
              TextField(
                controller: maxCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: fa
                      ? 'حداکثر دفعات (اختیاری)'
                      : 'Maximum occurrences (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(fa ? 'لغو' : 'Cancel'),
            ),
            FilledButton(
              onPressed: frequency == 'weekly' && weekdays.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(fa ? 'ذخیره' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && name.text.trim().isNotEmpty) {
      await state.updateRecurrence(
        TaskRecurrence(
          id: old.id,
          name: name.text.trim(),
          frequency: frequency,
          intervalValue: interval,
          weekdays: weekdays.toList(),
          monthDay: old.monthDay,
          startAt: old.startAt,
          endAt: endAt?.millisecondsSinceEpoch,
          maxOccurrences: int.tryParse(maxCtrl.text.trim()),
          isActive: old.isActive,
          createdAt: old.createdAt,
          updatedAt: old.updatedAt,
        ),
      );
    }

    name.dispose();
    maxCtrl.dispose();
  }

  String _frequency(String f, bool fa) => switch (f) {
        'daily' => fa ? 'روزانه' : 'Daily',
        'weekly' => fa ? 'هفتگی' : 'Weekly',
        'monthly' => fa ? 'ماهانه' : 'Monthly',
        _ => fa ? 'اختصاصی' : 'Custom',
      };

  Future<void> _create(
    BuildContext context,
    AppState state,
    bool fa,
  ) async {
    final name = TextEditingController();
    final maxCtrl = TextEditingController();

    String frequency = 'daily';
    int interval = 1;
    final weekdays = <int>{};
    DateTime? endAt;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(fa ? 'ساخت الگوی تکرار' : 'Create recurrence'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: fa ? 'نام الگو' : 'Pattern name',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: frequency,
                decoration: InputDecoration(
                  labelText: fa ? 'نوع تکرار' : 'Frequency',
                ),
                items: [
                  DropdownMenuItem(
                    value: 'daily',
                    child: Text(fa ? 'روزانه' : 'Daily'),
                  ),
                  DropdownMenuItem(
                    value: 'weekly',
                    child: Text(fa ? 'هفتگی' : 'Weekly'),
                  ),
                  DropdownMenuItem(
                    value: 'monthly',
                    child: Text(fa ? 'ماهانه' : 'Monthly'),
                  ),
                  DropdownMenuItem(
                    value: 'custom',
                    child: Text(fa ? 'اختصاصی' : 'Custom'),
                  ),
                ],
                onChanged: (v) => set(() => frequency = v ?? 'daily'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: interval,
                decoration: InputDecoration(
                  labelText: fa ? 'فاصله تکرار' : 'Repeat interval',
                ),
                items: List.generate(12, (i) => i + 1)
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text('$v'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => set(() => interval = v ?? 1),
              ),
              if (frequency == 'weekly') ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(fa ? 'روزهای هفته' : 'Days of week'),
                ),
                Wrap(
                  spacing: 4,
                  children: [1, 2, 3, 4, 5, 6, 7]
                      .map(
                        (day) => FilterChip(
                          label: Text(
                            fa
                                ? ['', 'د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'][day]
                                : ['', 'M', 'T', 'W', 'T', 'F', 'S', 'S'][day],
                          ),
                          selected: weekdays.contains(day),
                          onSelected: (v) => set(() {
                            if (v) {
                              weekdays.add(day);
                            } else {
                              weekdays.remove(day);
                            }
                          }),
                        ),
                      )
                      .toList(),
                ),
              ],
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: endAt != null &&
                            endAt!.isAfter(DateTime.now())
                        ? endAt!
                        : DateTime.now().add(const Duration(days: 90)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );

                  if (d != null) {
                    set(
                      () => endAt = DateTime(
                        d.year,
                        d.month,
                        d.day,
                        23,
                        59,
                        59,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.event_available),
                label: Text(
                  endAt == null
                      ? (fa ? 'بدون تاریخ پایان' : 'No end date')
                      : '${endAt!.year}/${endAt!.month}/${endAt!.day}',
                ),
              ),
              TextField(
                controller: maxCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: fa
                      ? 'حداکثر دفعات (اختیاری)'
                      : 'Maximum occurrences (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(fa ? 'لغو' : 'Cancel'),
            ),
            FilledButton(
              onPressed: frequency == 'weekly' && weekdays.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(fa ? 'ساخت' : 'Create'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && name.text.trim().isNotEmpty) {
      await state.addRecurrence(
        name: name.text.trim(),
        frequency: frequency,
        intervalValue: interval,
        weekdays: weekdays.toList(),
        startAt: DateTime.now(),
        endAt: endAt,
        maxOccurrences: int.tryParse(maxCtrl.text.trim()),
      );
    }

    name.dispose();
    maxCtrl.dispose();
  }
}
