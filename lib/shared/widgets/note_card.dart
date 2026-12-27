import 'package:flutter/material.dart';
import '../../data/models/note.dart';

class NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool selectionMode;
  final String? categoryName;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    this.onLongPress,
    this.selected = false,
    this.selectionMode = false,
    this.categoryName,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = Color(note.color);
    final isLight = bg.computeLuminance() > 0.6;
    final fg = isLight ? Colors.black87 : Colors.white;

    return Card(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: selected
            ? BorderSide(color: scheme.primary, width: 2)
            : BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (selectionMode)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        size: 20,
                        color: scheme.primary,
                      ),
                    ),
                  if (note.isPinned)
                    Icon(Icons.push_pin,
                        size: 16, color: fg.withValues(alpha: 0.7)),
                  const Spacer(),
                  if (categoryName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: fg.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        categoryName!,
                        style: TextStyle(
                            fontSize: 11, color: fg.withValues(alpha: 0.8)),
                      ),
                    ),
                ],
              ),
              if (note.title.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  note.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: fg,
                  ),
                ),
              ],
              if (note.plainText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  note.plainText,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: fg.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
