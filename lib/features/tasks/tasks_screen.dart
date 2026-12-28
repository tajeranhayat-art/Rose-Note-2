
  Future<void> _create(BuildContext context, AppState state, bool fa) async {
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
                  onChanged: (v) => set(() => frequency = v ?? 'daily'),
                ),
                const SizedBox(height: 12),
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
                  const SizedBox(height: 12),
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
                            onSelected: (selected) {
                              set(() {
                                if (selected) {
                                  weekdays.add(day);
                                } else {
                                  weekdays.remove(day);
                                }
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(
                        const Duration(days: 90),
                      ),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) {
                      set(() {
                        endAt = DateTime(
                          d.year,
                          d.month,
                          d.day,
                          23,
                          59,
                          59,
                        );
                      });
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(fa ? 'انصراف' : 'Cancel'),
            ),
            FilledButton(
              onPressed: frequency == 'weekly' && weekdays.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(fa ? 'ساخت الگو' : 'Create'),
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
