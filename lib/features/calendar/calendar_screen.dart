import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../app/app_state.dart';
import '../../core/utils/calendar_utils.dart';
import '../../data/models/task_item.dart';

enum _CalendarView { month, week, day }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late Jalali _focused;
  late Jalali _selected;
  _CalendarView _view = _CalendarView.month;
  Map<String, List<Map<String, dynamic>>> _holidays = {};

  @override
  void initState() { super.initState(); _focused = Jalali.now(); _selected = Jalali.now(); _loadHolidays(); }
  Future<void> _loadHolidays() async {
    try {
      final raw = await rootBundle.loadString('assets/data/iran_holidays.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _holidays = data.map((k, v) => MapEntry(k, List<Map<String, dynamic>>.from(
          (v as List).map((e) => Map<String, dynamic>.from(e as Map)),
        )));
      });
    } catch (_) {}
  }

  DateTime _date(Jalali j) => j.toDateTime();
  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
  List<TaskItem> _tasksFor(AppState state, DateTime date) => state.tasks.where((t) => t.dueAt != null && _sameDay(DateTime.fromMillisecondsSinceEpoch(t.dueAt!), date)).toList();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>(); final fa = state.locale.languageCode == 'fa';
    final scheme = Theme.of(context).colorScheme;
    final useJalali = state.calendarType == 'jalali';
    final focusedGregorian = _date(_focused);
    final year = useJalali ? _focused.year : focusedGregorian.year;
    final month = useJalali ? _focused.month : focusedGregorian.month;
    final monthLen = useJalali ? _focused.monthLength : DateTime(year, month + 1, 0).day;
    final startOffset = useJalali ? Jalali(year, month, 1).weekDay - 1 : (DateTime(year, month, 1).weekday + 1) % 7;
    final holidays = _holidays['${_focused.year}']?.where((h) => h['month'] == _focused.month).toList() ?? [];
    const monthNames = ['', 'فروردین','اردیبهشت','خرداد','تیر','مرداد','شهریور','مهر','آبان','آذر','دی','بهمن','اسفند'];
    const weekdaysFa = ['ش','ی','د','س','چ','پ','ج'];
    const weekdaysEn = ['Sat','Sun','Mon','Tue','Wed','Thu','Fri'];
    const monthsEn = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    final weekdays = useJalali ? weekdaysFa : weekdaysEn;
    final title = useJalali ? '${monthNames[month]} $year' : '${monthsEn[month - 1]} $year';
    final selectedDate = _date(_selected);
    final selectedTasks = _tasksFor(state, selectedDate);
    return Directionality(textDirection: fa ? TextDirection.rtl : TextDirection.ltr, child: Scaffold(
      appBar: AppBar(title: Text(fa ? 'تقویم و برنامه‌ریزی' : 'Calendar & planner'), actions: [
        IconButton(icon: const Icon(Icons.today), tooltip: fa ? 'امروز' : 'Today', onPressed: () => setState(() { _focused = Jalali.now(); _selected = Jalali.now(); })),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<_CalendarView>(segments: [
          ButtonSegment(value: _CalendarView.month, label: Text(fa ? 'ماه' : 'Month'), icon: const Icon(Icons.calendar_month)),
          ButtonSegment(value: _CalendarView.week, label: Text(fa ? 'هفته' : 'Week'), icon: const Icon(Icons.view_week)),
          ButtonSegment(value: _CalendarView.day, label: Text(fa ? 'روز' : 'Day'), icon: const Icon(Icons.today)),
        ], selected: {_view}, onSelectionChanged: (v) => setState(() => _view = v.first)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(onPressed: () => _previous(useJalali), icon: const Icon(Icons.chevron_left)),
          Text(_view == _CalendarView.day ? (useJalali ? CalendarUtils.formatJalali(selectedDate, withWeekday: true) : CalendarUtils.formatGregorian(selectedDate)) : title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          IconButton(onPressed: () => _next(useJalali), icon: const Icon(Icons.chevron_right)),
        ]),
        if (_view == _CalendarView.month) ...[
          Row(children: weekdays.map((d) => Expanded(child: Center(child: Text(d, style: TextStyle(color: scheme.outline, fontWeight: FontWeight.w700))))).toList()),
          const SizedBox(height: 8),
          GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 5, crossAxisSpacing: 5),
            itemCount: startOffset + monthLen, itemBuilder: (_,i) {
              if (i < startOffset) return const SizedBox.shrink();
              final day = i - startOffset + 1;
              final dt = useJalali ? Jalali(year, month, day).toDateTime() : DateTime(year, month, day);
              final j = Jalali.fromDateTime(dt);
              return _dayCell(context, state, j, dt, holidays.any((h) => h['day'] == j.day), fa, useJalali ? j.day : dt.day);
            }),
        ] else if (_view == _CalendarView.week) ...[
          _weekGrid(context, state, fa, useJalali),
        ] else ...[
          _dayHeader(context, state, fa, useJalali),
        ],
        const SizedBox(height: 18),
        Row(children: [Text(fa ? 'وظایف این روز' : 'Tasks for this day', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), const Spacer(), Text('${selectedTasks.length}', style: TextStyle(color: scheme.outline))]),
        const SizedBox(height: 8),
        if (selectedTasks.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Center(child: Text(fa ? 'برای این روز وظیفه‌ای ثبت نشده است' : 'No tasks for this day'))),
        ...selectedTasks.map((t) => _taskTile(context, state, t, fa)),
        if (holidays.any((h) => h['day'] == _selected.day)) ...[
          const SizedBox(height: 10), ...holidays.where((h) => h['day'] == _selected.day).map((h) => ListTile(leading: Icon(Icons.celebration, color: scheme.error), title: Text(h['title']?.toString() ?? ''))),
        ],
      ]),
    ));
  }

  Widget _dayCell(BuildContext context, AppState state, Jalali j, DateTime dt, bool holiday, bool fa, int dayNumber) {
    final scheme = Theme.of(context).colorScheme; final today = _sameDay(dt, DateTime.now()); final selected = _sameDay(dt, _date(_selected));
    final tasks = _tasksFor(state, dt);
    return InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() { _selected = j; _focused = j; }), child: Container(
      decoration: BoxDecoration(color: selected ? scheme.primaryContainer : today ? scheme.secondaryContainer : holiday ? scheme.errorContainer.withValues(alpha:.5) : null, borderRadius: BorderRadius.circular(12), border: selected ? Border.all(color: scheme.primary, width: 1.5) : null),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('$dayNumber', style: TextStyle(fontWeight: today || selected ? FontWeight.w900 : FontWeight.w500, color: holiday ? scheme.error : null)),
        if (tasks.isNotEmpty) Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(tasks.length > 3 ? 3 : tasks.length, (_) => Container(width: 4,height: 4,margin: const EdgeInsets.symmetric(horizontal:1),decoration: BoxDecoration(color: scheme.primary,borderRadius: BorderRadius.circular(4)))))
      ])));
  }

  Widget _weekGrid(BuildContext context, AppState state, bool fa, bool useJalali) {
    final date = _date(_selected); final saturdayOffset = (date.weekday + 1) % 7;
    final start = DateTime(date.year,date.month,date.day).subtract(Duration(days:saturdayOffset));
    return GridView.builder(shrinkWrap:true, physics:const NeverScrollableScrollPhysics(), itemCount:7,
      gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:7,mainAxisSpacing:5,crossAxisSpacing:5),
      itemBuilder:(ctx,i) { final dt=start.add(Duration(days:i)); final j=Jalali.fromDateTime(dt); return _dayCell(context,state,j,dt,false,fa,useJalali ? j.day : dt.day); });
  }

  Widget _dayHeader(BuildContext context, AppState state, bool fa, bool useJalali) {
    final dt = _date(_selected); final tasks = _tasksFor(state,dt);
    return Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      Text('${useJalali ? _selected.day : dt.day}', style: const TextStyle(fontSize:42,fontWeight:FontWeight.w900)),
      Text(useJalali ? CalendarUtils.formatJalali(dt, withWeekday: true) : CalendarUtils.formatGregorian(dt)),
      const SizedBox(height:10), Text(fa ? '${tasks.length} وظیفه در این روز' : '${tasks.length} tasks today'),
    ])));
  }

  Widget _taskTile(BuildContext context, AppState state, TaskItem task, bool fa) => Card(child: ListTile(
    leading: Checkbox(value: task.isDone, onChanged: (_) => state.toggleTask(task)),
    title: Text(task.title, style: TextStyle(decoration: task.isDone ? TextDecoration.lineThrough : null)),
    subtitle: task.dueAt == null ? null : Text(TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(task.dueAt!)).format(context)),
    onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(title: Text(task.title), content: Text(task.description.isEmpty ? (fa ? 'بدون توضیحات' : 'No description') : task.description), actions: [TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(fa?'بستن':'Close'))]))));

  void _previous(bool useJalali) => setState(() {
    if (_view == _CalendarView.day) _selected = _selected.addDays(-1);
    else if (_view == _CalendarView.week) _selected = _selected.addDays(-7);
    else if (useJalali) _focused = _focused.month == 1 ? Jalali(_focused.year-1,12,1) : Jalali(_focused.year,_focused.month-1,1);
    else { final d = _date(_focused); _focused = Jalali.fromDateTime(DateTime(d.year,d.month-1,1)); _selected = _focused; }
    if (_view != _CalendarView.month) _focused = _selected;
  });
  void _next(bool useJalali) => setState(() {
    if (_view == _CalendarView.day) _selected = _selected.addDays(1);
    else if (_view == _CalendarView.week) _selected = _selected.addDays(7);
    else if (useJalali) _focused = _focused.month == 12 ? Jalali(_focused.year+1,1,1) : Jalali(_focused.year,_focused.month+1,1);
    else { final d = _date(_focused); _focused = Jalali.fromDateTime(DateTime(d.year,d.month+1,1)); _selected = _focused; }
    if (_view != _CalendarView.month) _focused = _selected;
  });
}
