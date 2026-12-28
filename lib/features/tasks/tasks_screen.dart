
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
          onPressed: () => _showEditor(context, state, fa),
          icon: const Icon(Icons.add),
          label: Text(fa ? 'الگوی جدید' : 'New pattern'),
        ),
        body: state.recurrences.isEmpty
            ? Center(
                child: Text(
                  fa ? 'هنوز الگویی نساخته‌اید' : 'No patterns created',
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: state.recurrences.length,
                itemBuilder: (context, index) {
                  final r = state.recurrences[index];

                  return Card(
                    child: ListTile(
                      leading: Switch(
                        value: r.isActive,
                        onChanged: (value) =>
                            state.setRecurrenceActive(r, value),
                      ),
                      title: Text(r.name),
                      subtitle: Text(
                        '${_frequency(r.frequency, fa)} • '
                        '${fa ? 'هر' : 'Every'} ${r.intervalValue}',
                      ),
                      onTap: () =>
                          _showEditor(context, state, fa, old: r),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmDelete(
                          context,
                          state,
                          r,
                          fa,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  String _frequency(String frequency, bool fa) {
    switch (frequency) {
      case 'daily':
        return fa ? 'روزانه' : 'Daily';
      case 'weekly':
        return fa ? 'هفتگی' : 'Weekly';
      case 'monthly':
        return fa ? 'ماهانه' : 'Monthly';
      default:
        return fa ? 'اختصاصی' : 'Custom';
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState state,
    TaskRecurrence recurrence,
    bool fa,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(fa ? 'حذف الگو' : 'Delete pattern'),
        content: Text(
          fa
              ? 'این الگوی تکرار حذف شود؟'
              : 'Delete this recurrence pattern?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(fa ? 'انصراف' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(fa ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );

    if (result == true) {
      await state.deleteRecurrence(recurrence);
    }
  }

  Future<void> _showEditor(
    BuildContext context,
    AppState state,
    bool fa, {
    TaskRecurrence? old,
  }) async {
    final name = TextEditingController(text: old?.name ?? '');
    final maxCtrl = TextEditingController(
      text: old?.maxOccurrences?.toString() ?? '',
    );

    String frequency = old?.frequency ?? 'daily';
    int interval = old?.intervalValue ?? 1;

    final weekdays = <int>{...?old?.weekdays};

    DateTime? endAt = old?.endAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(old!.endAt!);

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            old == null
                ? (fa ? 'ساخت الگوی تکرار' : 'Create pattern')
                : (fa ? 'ویرایش الگو' : 'Edit pattern'),
          ),
          content: SingleChildScrollView(
            child: Column(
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
                    labelText: fa ? 'فاصله تکرار' : 'Repeat interval',
                  ),
                  items: List.generate(12, (i) => i + 1)
                      .map(
                        (value) => DropdownMenuItem(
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
                    child: Text(fa ? 'روزهای هفته' : 'Weekdays'),
                  ),
                  Wrap(
                    spacing: 5,
                    children: List.generate(7, (index) {
                      final day = index + 1;
                      final labels = fa
                          ? ['د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی']
                          : ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

                      return FilterChip(
                        label: Text(labels[index]),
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
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(
                    endAt == null
                        ? (fa ? 'بدون تاریخ پایان' : 'No end date')
                        : '${endAt!.year}/${endAt!.month}/${endAt!.day}',
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: endAt ??
                          DateTime.now().add(
                            const Duration(days: 90),
                          ),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );

                    if (picked != null) {
                      setDialogState(() {
                        endAt = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          23,
                          59,
                          59,
                        );
                      });
                    }
                  },
                ),
                TextButton(
                  onPressed: () {
                    setDialogState(() {
                      endAt = null;
                    });
                  },
                  child: Text(
                    fa ? 'پاک کردن تاریخ پایان' : 'Clear end date',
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(fa ? 'انصراف' : 'Cancel'),
            ),
            FilledButton(
              onPressed: name.text.trim().isEmpty ||
                      (frequency == 'weekly' && weekdays.isEmpty)
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(fa ? 'ذخیره' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (result == true && name.text.trim().isNotEmpty) {
      final maxOccurrences = int.tryParse(maxCtrl.text.trim());

      if (old == null) {
        await state.addRecurrence(
          name: name.text.trim(),
          frequency: frequency,
          intervalValue: interval,
          weekdays: weekdays.toList()..sort(),
          startAt: DateTime.now(),
          endAt: endAt,
          maxOccurrences: maxOccurrences,
        );
      } else {
        await state.updateRecurrence(
          TaskRecurrence(
            id: old.id,
            name: name.text.trim(),
            frequency: frequency,
            intervalValue: interval,
            weekdays: weekdays.toList()..sort(),
            monthDay: old.monthDay,
            startAt: old.startAt,
            endAt: endAt?.millisecondsSinceEpoch,
            maxOccurrences: maxOccurrences,
            isActive: old.isActive,
            createdAt: old.createdAt,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
    }

    name.dispose();
    maxCtrl.dispose();
  }
}
