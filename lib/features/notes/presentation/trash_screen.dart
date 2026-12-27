import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_state.dart';
import '../../../shared/widgets/note_card.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isFa = state.locale.languageCode == 'fa';
    return Directionality(
      textDirection: isFa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isFa ? 'سطل زباله' : 'Trash'),
          actions: [
            if (state.trashNotes.isNotEmpty)
              TextButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title:
                          Text(isFa ? 'خالی کردن سطل زباله؟' : 'Empty trash?'),
                      content: Text(isFa
                          ? 'همه یادداشت‌ها برای همیشه حذف می‌شوند.'
                          : 'All notes will be permanently deleted.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(isFa ? 'لغو' : 'Cancel')),
                        FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(isFa ? 'حذف' : 'Delete')),
                      ],
                    ),
                  );
                  if (ok == true) await state.emptyTrash();
                },
                child: Text(isFa ? 'خالی کردن' : 'Empty'),
              ),
          ],
        ),
        body: state.trashNotes.isEmpty
            ? Center(
                child: Text(isFa ? 'سطل زباله خالی است' : 'Trash is empty'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: state.trashNotes.length,
                itemBuilder: (_, i) {
                  final n = state.trashNotes[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NoteCard(
                      note: n,
                      onTap: () async {
                        final action = await showModalBottomSheet<String>(
                          context: context,
                          builder: (ctx) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.restore),
                                  title: Text(isFa ? 'بازیابی' : 'Restore'),
                                  onTap: () => Navigator.pop(ctx, 'restore'),
                                ),
                                ListTile(
                                  leading: const Icon(Icons.delete_forever,
                                      color: Colors.red),
                                  title: Text(
                                      isFa ? 'حذف دائمی' : 'Delete forever'),
                                  onTap: () => Navigator.pop(ctx, 'delete'),
                                ),
                              ],
                            ),
                          ),
                        );
                        if (action == 'restore') await state.restoreNote(n.id);
                        if (action == 'delete')
                          await state.permanentDeleteNote(n.id);
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }
}
