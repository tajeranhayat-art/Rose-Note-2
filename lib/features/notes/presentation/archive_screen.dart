import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_state.dart';
import '../../../shared/widgets/note_card.dart';
import 'editor_screen.dart';

class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isFa = state.locale.languageCode == 'fa';
    return Directionality(
      textDirection: isFa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(isFa ? 'آرشیو' : 'Archive')),
        body: state.archivedNotes.isEmpty
            ? Center(child: Text(isFa ? 'آرشیو خالی است' : 'Archive is empty'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: state.archivedNotes.length,
                itemBuilder: (_, i) {
                  final n = state.archivedNotes[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NoteCard(
                      note: n,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => EditorScreen(noteId: n.id)),
                        );
                        state.refreshAll();
                      },
                      onLongPress: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(
                                isFa ? 'خارج کردن از آرشیو؟' : 'Unarchive?'),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(isFa ? 'خیر' : 'No')),
                              FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(isFa ? 'بله' : 'Yes')),
                            ],
                          ),
                        );
                        if (ok == true) await state.toggleArchive(n);
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }
}
