import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../app/app_state.dart';
import '../../core/utils/calendar_utils.dart';
import '../../data/models/task_item.dart';
import '../../data/models/task_recurrence.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fa = state.locale.languageCode == 'fa';

    final now = DateTime.now();
    final startToday = DateTime(now.year, now.month, now.day);
    final endToday = startToday.add(const Duration(days: 1));

    final startTodayMs = startToday.millisecondsSinceEpoch;
    final endTodayMs = endToday.millisecondsSinceEpoch;

    final openTasks = state.tasks
        .where((task) => !task.isDone && task.parentId == null)
        .toList();

    final today = openTasks.where((task) {
      return task.dueAt != null &&
          task.dueAt! >= startTodayMs &&
          task.dueAt! < endTodayMs;
    }).toList();

    final overdue = openTasks.where((task) {
      return task.dueAt != null && task.dueAt! < startTodayMs;
    }).toList();

    final upcoming = openTasks.where((task) {
      return task.dueAt == null || task.dueAt! >= endTodayMs;
    }).toList();

    final done = state.tasks
        .where((task) => task.isDone && task.parentId == null)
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
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RecurrenceScreen(),
                  ),
                );
              },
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

  Widget _empty(bool fa) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.task_alt_rounded, size: 64),
          const SizedBox(height: 12),
          Text(
            fa ? 'هنوز وظیفه‌ای ثبت نشده است' : 'No tasks yet',
          ),
          const SizedBox(height: 6),
          Text(
            fa
                ? 'کارهای مهمت را اینجا برنامه‌ریزی کن'
                : 'Plan your work here',
          ),
        ],
      ),
    );
  }

  Widget _summary(
    AppState state,
    bool fa,
    int today,
    int overdue,
    int upcoming,
  ) {
    final completed = state.tasks
        .where((task) => task.isDone && task.parentId == null)
        .length;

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
                _metric(
                  fa ? 'عقب‌افتاده' : 'Overdue',
                  overdue.toString(),
                ),
                _metric(
                  fa ? 'آینده' : 'Upcoming',
                  upcoming.toString(),
                ),
                _metric(
                  fa ? 'انجام‌شده' : 'Done',
                  completed.toString(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Expanded(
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
  }

  Widget _group(
    BuildContext context,
    String title,
    List<TaskItem> items,
    AppState state,
    bool fa,
    Color accent,
  ) {
    return Padding(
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
            (task) => _taskTile(context, task, state, fa),
          ),
        ],
      ),
    );
  }

  Widget _taskTile(
    BuildContext context,
    TaskItem task,
    AppState state,
    bool fa,
  ) {
    final children = state.tasks
        .where((item) => item.parentId == task.id)
        .toList();

    final due = task.dueAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(task.dueAt!);

    return Card(
      margin: const EdgeInsets.only(bottom: 7),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsetsDirectional.only(
              start: 8,
              end: 8,
            ),
            leading: Checkbox(
              value: task.isDone,
              onChanged: (_) => state.toggleTask(task),
            ),
            title: Text(
              task.title,
              style: TextStyle(
                decoration: task.isDone
                    ? TextDecoration.lineThrough
                    : null,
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
              onSelected: (value) async {
                if (value == 'sub') {
                  await _addTask(
                    context,
                    state,
                    fa,
                    parent: task,
                  );
                }

                if (value == 'delete') {
                  await state.deleteTask(task.id);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: 'sub',
                  child: Text(
                    fa ? 'افزودن زیر‌وظیفه' : 'Add subtask',
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Text(
                    fa ? 'حذف وظیفه' : 'Delete task',
                  ),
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
                children: children.map((subtask) {
                  return Row(
                    children: [
                      Checkbox(
                        value: subtask.isDone,
                        visualDensity: VisualDensity.compact,
                        onChanged: (_) => state.toggleTask(subtask),
                      ),
                      Expanded(
                        child: Text(
                          subtask.title,
                          style: TextStyle(
                            fontSize: 13,
                            decoration: subtask.isDone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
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

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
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
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: fa ? 'عنوان وظیفه' : 'Task title',
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final selectedDate =
                            state.calendarType == 'jalali'
                                ? await _pickJalaliDate(
                                    dialogContext,
                                    initialDate: due ?? DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                    fa: fa,
                                  )
                                : await showDatePicker(
                                    context: dialogContext,
                                    initialDate: due ?? DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );

                        if (selectedDate == null) return;

                        final selectedTime = await showTimePicker(
                          context: dialogContext,
                          initialTime: TimeOfDay.fromDateTime(
                            due ?? DateTime(
                              selectedDate.year,
                              selectedDate.month,
                              selectedDate.day,
                              9,
                            ),
                          ),
                        );

                        setDialogState(() {
                          due = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                            selectedTime?.hour ?? 9,
                            selectedTime?.minute ?? 0,
                          );
                        });
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        due == null
                            ? (fa
                                ? 'تعیین تاریخ و ساعت'
                                : 'Set date & time')
                            : '${state.calendarType == 'jalali' ? CalendarUtils.formatJalali(due!) : CalendarUtils.formatGregorian(due!)} '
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
                      onChanged: (value) {
                        setDialogState(() {
                          reminder = value;
                        });
                      },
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
                              (value) => DropdownMenuItem<int>(
                                value: value,
                                child: Text(
                                  value == 1440
                                      ? (fa ? 'یک روز قبل' : '1 day before')
                                      : '$value ${fa ? 'دقیقه قبل' : 'minutes before'}',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            before = value ?? 30;
                          });
                        },
                      ),
                    if (parent == null &&
                        state.recurrences.any((item) => item.isActive))
                      DropdownButtonFormField<String>(
                        value: recurrenceId,
                        decoration: InputDecoration(
                          labelText: fa ? 'الگوی تکرار' : 'Repeat pattern',
                        ),
                        items: [
                          DropdownMenuItem<String>(
                            value: '',
                            child: Text(
                              fa ? 'بدون تکرار' : 'No recurrence',
                            ),
                          ),
                          ...state.recurrences
                              .where((item) => item.isActive)
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text(item.name),
                                ),
                              ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            recurrenceId = value ?? '';
                          });
                        },
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: Text(fa ? 'انصراف' : 'Cancel'),
                ),
                FilledButton(
                  onPressed: title.text.trim().isEmpty
                      ? null
                      : () {
                          Navigator.pop(dialogContext, true);
                        },
                  child: Text(fa ? 'ذخیره' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && title.text.trim().isNotEmpty) {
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

  Future<DateTime?> _pickJalaliDate(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
    required bool fa,
  }) async {
    final initialJalali = Jalali.fromDateTime(initialDate);
    final firstJalali = Jalali.fromDateTime(firstDate);
    final lastJalali = Jalali.fromDateTime(lastDate);

    const monthNamesFa = [
      'فروردین',
      'اردیبهشت',
      'خرداد',
      'تیر',
      'مرداد',
      'شهریور',
      'مهر',
      'آبان',
      'آذر',
      'دی',
      'بهمن',
      'اسفند',
    ];

    const monthNamesEn = [
      'Farvardin',
      'Ordibehesht',
      'Khordad',
      'Tir',
      'Mordad',
      'Shahrivar',
      'Mehr',
      'Aban',
      'Azar',
      'Dey',
      'Bahman',
      'Esfand',
    ];

    const weekdaysFa = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    const weekdaysEn = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];

    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        var visibleMonth = initialJalali.withDay(1);

        return StatefulBuilder(
          builder: (dialogContext, setPickerState) {
            final monthIndex =
                visibleMonth.year * 12 + visibleMonth.month;
            final firstMonthIndex =
                firstJalali.year * 12 + firstJalali.month;
            final lastMonthIndex =
                lastJalali.year * 12 + lastJalali.month;

            final offset = visibleMonth.weekDay - 1;
            final daysInMonth = visibleMonth.monthLength;
            final selectedJalali = Jalali.fromDateTime(initialDate);

            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              title: Row(
                children: [
                  IconButton(
                    onPressed: monthIndex > firstMonthIndex
                        ? () {
                            setPickerState(() {
                              visibleMonth =
                                  visibleMonth.addMonths(-1);
                            });
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${fa ? monthNamesFa[visibleMonth.month - 1] : monthNamesEn[visibleMonth.month - 1]} ${visibleMonth.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: monthIndex < lastMonthIndex
                        ? () {
                            setPickerState(() {
                              visibleMonth =
                                  visibleMonth.addMonths(1);
                            });
                          }
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              content: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: (fa ? weekdaysFa : weekdaysEn)
                          .map(
                            (day) => Expanded(
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    day,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    GridView.count(
                      crossAxisCount: 7,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: List.generate(42, (index) {
                        final day = index - offset + 1;

                        if (day < 1 || day > daysInMonth) {
                          return const SizedBox.shrink();
                        }

                        final jalaliDay = Jalali(
                          visibleMonth.year,
                          visibleMonth.month,
                          day,
                        );

                        final converted = jalaliDay.toDateTime();

                        final date = DateTime(
                          converted.year,
                          converted.month,
                          converted.day,
                        );

                        final minDay = DateTime(
                          firstDate.year,
                          firstDate.month,
                          firstDate.day,
                        );

                        final maxDay = DateTime(
                          lastDate.year,
                          lastDate.month,
                          lastDate.day,
                        );

                        final enabled =
                            !date.isBefore(minDay) &&
                            !date.isAfter(maxDay);

                        final selected =
                            jalaliDay.year == selectedJalali.year &&
                            jalaliDay.month == selectedJalali.month &&
                            jalaliDay.day == selectedJalali.day;

                        return Padding(
                          padding: const EdgeInsets.all(2),
                          child: selected
                              ? FilledButton(
                                  onPressed: enabled
                                      ? () => Navigator.pop(
                                            dialogContext,
                                            date,
                                          )
                                      : null,
                                  style: FilledButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                  ),
                                  child: Text('$day'),
                                )
                              : TextButton(
                                  onPressed: enabled
                                      ? () => Navigator.pop(
                                            dialogContext,
                                            date,
                                          )
                                      : null,
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                  ),
                                  child: Text('$day'),
                                ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(fa ? 'انصراف' : 'Cancel'),
                ),
              ],
            );
          },
        );
      },
    );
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
          title: Text(
            fa ? 'الگوهای تکرار' : 'Recurrence patterns',
          ),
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
                    .map(
                      (item) => _tile(context, state, item, fa),
                    )
                    .toList(),
              ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    AppState state,
    TaskRecurrence recurrence,
    bool fa,
  ) {
    return Card(
      child: ListTile(
        leading: Switch(
          value: recurrence.isActive,
          onChanged: (value) {
            state.setRecurrenceActive(recurrence, value);
          },
        ),
        title: Text(recurrence.name),
        subtitle: Text(
          '${_frequency(recurrence.frequency, fa)} • '
          '${fa ? 'هر' : 'Every'} ${recurrence.intervalValue} '
          '${fa ? 'دوره' : 'interval(s)'}',
        ),
        onTap: () => _edit(
          context,
          state,
          recurrence,
          fa,
        ),
        trailing: IconButton(
          tooltip: fa ? 'حذف الگو' : 'Delete pattern',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(
            context,
            state,
            recurrence,
            fa,
          ),
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    AppState state,
    TaskRecurrence recurrence,
    bool fa,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(fa ? 'حذف الگو' : 'Delete pattern'),
        content: Text(
          fa
              ? 'این الگو حذف می‌شود. وظایف قبلی حفظ می‌شوند و از این الگو جدا خواهند شد.'
              : 'This pattern will be deleted. Existing tasks will be kept and detached from it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(fa ? 'انصراف' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(fa ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await state.deleteRecurrence(recurrence);
    }
  }

  String _frequency(String value, bool fa) {
    return switch (value) {
      'daily' => fa ? 'روزانه' : 'Daily',
      'weekly' => fa ? 'هفتگی' : 'Weekly',
      'monthly' => fa ? 'ماهانه' : 'Monthly',
      _ => fa ? 'اختصاصی' : 'Custom',
    };
  }

  List<DropdownMenuItem<String>> _frequencyItems(bool fa) {
    return [
      DropdownMenuItem<String>(
        value: 'daily',
        child: Text(fa ? 'روزانه' : 'Daily'),
      ),
      DropdownMenuItem<String>(
        value: 'weekly',
        child: Text(fa ? 'هفتگی' : 'Weekly'),
      ),
      DropdownMenuItem<String>(
        value: 'monthly',
        child: Text(fa ? 'ماهانه' : 'Monthly'),
      ),
      DropdownMenuItem<String>(
        value: 'custom',
        child: Text(fa ? 'اختصاصی' : 'Custom'),
      ),
    ];
  }

  bool _validMax(String value) {
    if (value.trim().isEmpty) return true;

    final number = int.tryParse(value.trim());
    return number != null && number >= 1;
  }

  bool _validMonthDay(String value) {
    if (value.trim().isEmpty) return true;

    final number = int.tryParse(value.trim());
    return number != null && number >= 1 && number <= 31;
  }

  bool _canSave({
    required String name,
    required String maxOccurrences,
    required String monthDay,
    required String frequency,
    required Set<int> weekdays,
  }) {
    if (name.trim().isEmpty) return false;
    if (!_validMax(maxOccurrences)) return false;
    if (!_validMonthDay(monthDay)) return false;

    if (frequency == 'weekly' && weekdays.isEmpty) {
      return false;
    }

    return true;
  }

  Widget _weekdaySelector(
    bool fa,
    Set<int> weekdays,
    StateSetter setDialogState,
  ) {
    const faDays = [
      '',
      'د',
      'س',
      'چ',
      'پ',
      'ج',
      'ش',
      'ی',
    ];

    const enDays = [
      '',
      'M',
      'T',
      'W',
      'T',
      'F',
      'S',
      'S',
    ];

    return Wrap(
      spacing: 4,
      children: List.generate(7, (index) {
        final day = index + 1;

        return FilterChip(
          label: Text(
            fa ? faDays[day] : enDays[day],
          ),
          selected: weekdays.contains(day),
          onSelected: (selected) {
            setDialogState(() {
              if (selected) {
                weekdays.add(day);
              } else {
                weekdays.remove(day);
              }
            });
          },
        );
      }),
    );
  }

  Future<DateTime?> _pickEndDate(
    BuildContext context,
    DateTime? current,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final initialDate = current != null && !current.isBefore(today)
        ? current
        : today.add(const Duration(days: 90));

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(2100),
    );

    if (selected == null) return null;

    return DateTime(
      selected.year,
      selected.month,
      selected.day,
      23,
      59,
      59,
    );
  }

  Widget _endDateControl(
    BuildContext context,
    bool fa,
    DateTime? endAt,
    ValueChanged<DateTime?> onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final selected = await _pickEndDate(
                context,
                endAt,
              );

              if (selected != null) {
                onChanged(selected);
              }
            },
            icon: const Icon(Icons.event_available),
            label: Text(
              endAt == null
                  ? (fa ? 'بدون تاریخ پایان' : 'No end date')
                  : '${endAt.year}/${endAt.month}/${endAt.day}',
            ),
          ),
        ),
        if (endAt != null)
          IconButton(
            tooltip: fa ? 'حذف تاریخ پایان' : 'Clear end date',
            onPressed: () => onChanged(null),
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }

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
    final monthDayCtrl = TextEditingController(
      text: old.monthDay?.toString() ?? '',
    );

    String frequency = old.frequency;
    int interval = old.intervalValue;

    final weekdays = old.weekdays.toSet();

    DateTime? endAt = old.endAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(old.endAt!);

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final canSave = _canSave(
              name: name.text,
              maxOccurrences: maxCtrl.text,
              monthDay: monthDayCtrl.text,
              frequency: frequency,
              weekdays: weekdays,
            );

            return AlertDialog(
              title: Text(
                fa ? 'ویرایش الگوی تکرار' : 'Edit recurrence',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: name,
                      onChanged: (_) => setDialogState(() {}),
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
                      items: _frequencyItems(fa),
                      onChanged: (value) {
                        setDialogState(() {
                          frequency = value ?? 'daily';
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: interval,
                      decoration: InputDecoration(
                        labelText: fa
                            ? 'فاصله تکرار'
                            : 'Repeat interval',
                      ),
                      items: List.generate(
                        12,
                        (index) => index + 1,
                      )
                          .map(
                            (value) => DropdownMenuItem<int>(
                              value: value,
                              child: Text('$value'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          interval = value ?? 1;
                        });
                      },
                    ),
                    if (frequency == 'weekly') ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          fa ? 'روزهای هفته' : 'Days of week',
                        ),
                      ),
                      _weekdaySelector(
                        fa,
                        weekdays,
                        setDialogState,
                      ),
                    ],
                    if (frequency == 'monthly') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: monthDayCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: InputDecoration(
                          labelText: fa
                              ? 'روز ماه (۱ تا ۳۱، اختیاری)'
                              : 'Day of month (1–31, optional)',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _endDateControl(
                      dialogContext,
                      fa,
                      endAt,
                      (value) {
                        setDialogState(() {
                          endAt = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: maxCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: fa
                            ? 'حداکثر دفعات (اختیاری)'
                            : 'Maximum occurrences (optional)',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: Text(fa ? 'لغو' : 'Cancel'),
                ),
                FilledButton(
                  onPressed: canSave
                      ? () => Navigator.pop(dialogContext, true)
                      : null,
                  child: Text(fa ? 'ذخیره' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await state.updateRecurrence(
        TaskRecurrence(
          id: old.id,
          name: name.text.trim(),
          frequency: frequency,
          intervalValue: interval,
          weekdays: weekdays.toList(),
          monthDay: frequency == 'monthly'
              ? int.tryParse(monthDayCtrl.text.trim())
              : null,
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
    monthDayCtrl.dispose();
  }

  Future<void> _create(
    BuildContext context,
    AppState state,
    bool fa,
  ) async {
    final name = TextEditingController();
    final maxCtrl = TextEditingController();
    final monthDayCtrl = TextEditingController();

    String frequency = 'daily';
    int interval = 1;

    final weekdays = <int>{};
    DateTime? endAt;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final canSave = _canSave(
              name: name.text,
              maxOccurrences: maxCtrl.text,
              monthDay: monthDayCtrl.text,
              frequency: frequency,
              weekdays: weekdays,
            );

            return AlertDialog(
              title: Text(
                fa ? 'ساخت الگوی تکرار' : 'Create recurrence',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: name,
                      onChanged: (_) => setDialogState(() {}),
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
                      items: _frequencyItems(fa),
                      onChanged: (value) {
                        setDialogState(() {
                          frequency = value ?? 'daily';
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: interval,
                      decoration: InputDecoration(
                        labelText: fa
                            ? 'فاصله تکرار'
                            : 'Repeat interval',
                      ),
                      items: List.generate(
                        12,
                        (index) => index + 1,
                      )
                          .map(
                            (value) => DropdownMenuItem<int>(
                              value: value,
                              child: Text('$value'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          interval = value ?? 1;
                        });
                      },
                    ),
                    if (frequency == 'weekly') ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          fa ? 'روزهای هفته' : 'Days of week',
                        ),
                      ),
                      _weekdaySelector(
                        fa,
                        weekdays,
                        setDialogState,
                      ),
                    ],
                    if (frequency == 'monthly') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: monthDayCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: InputDecoration(
                          labelText: fa
                              ? 'روز ماه (۱ تا ۳۱، اختیاری)'
                              : 'Day of month (1–31, optional)',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _endDateControl(
                      dialogContext,
                      fa,
                      endAt,
                      (value) {
                        setDialogState(() {
                          endAt = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: maxCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: fa
                            ? 'حداکثر دفعات (اختیاری)'
                            : 'Maximum occurrences (optional)',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: Text(fa ? 'انصراف' : 'Cancel'),
                ),
                FilledButton(
                  onPressed: canSave
                      ? () => Navigator.pop(dialogContext, true)
                      : null,
                  child: Text(fa ? 'ساخت الگو' : 'Create'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      await state.addRecurrence(
        name: name.text.trim(),
        frequency: frequency,
        intervalValue: interval,
        weekdays: weekdays.toList(),
        monthDay: frequency == 'monthly'
            ? int.tryParse(monthDayCtrl.text.trim())
            : null,
        startAt: DateTime.now(),
        endAt: endAt,
        maxOccurrences: int.tryParse(maxCtrl.text.trim()),
      );
    }

    name.dispose();
    maxCtrl.dispose();
    monthDayCtrl.dispose();
  }
}
