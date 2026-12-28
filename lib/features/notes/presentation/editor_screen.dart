import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_state.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/image_service.dart';
import '../../../data/models/note.dart';
import '../../../data/models/note_block.dart';
import '../../../data/repositories/note_repository.dart';
import '../../../data/models/task_item.dart';

/// Ordered block editor. Text, image and file blocks remain in their exact position.
class EditorScreen extends StatefulWidget {
  final String? noteId;
  const EditorScreen({super.key, this.noteId});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _titleCtrl = TextEditingController();
  final _repo = NoteRepository();
  final _imageService = ImageService();
  final _uuid = const Uuid();
  final Map<String, TextEditingController> _controllers = {};
  Note? _note;
  List<NoteBlock> _blocks = [];
  bool _loading = true;
  bool _saving = false;
  bool _saved = false;
  int _color = 0xFFFFFFFF;
  int _activeIndex = 0;
  Timer? _debounce;

  @override
  void initState() { super.initState(); _load(); }

  String _blockId(NoteBlock b) => b.id ?? _uuid.v4();
  bool _isText(NoteBlock b) => b.type != BlockType.image && b.type != BlockType.file;

  Future<void> _load() async {
    if (widget.noteId == null) { setState(() { _blocks = [_newParagraph()]; _loading = false; }); return; }
    final n = await _repo.getById(widget.noteId!);
    if (!mounted) return;
    if (n == null) { Navigator.pop(context); return; }
    _note = n; _titleCtrl.text = n.title; _color = n.color;
    _blocks = n.content.blocks.map((b) => _withId(b)).toList();
    if (_blocks.isEmpty) _blocks = [_newParagraph()];
    _syncControllers();
    setState(() => _loading = false);
  }

  NoteBlock _newParagraph() => NoteBlock(type: BlockType.paragraph, text: '', id: _uuid.v4());
  NoteBlock _withId(NoteBlock b) => NoteBlock(type: b.type, text: b.text, bold: b.bold,
    italic: b.italic, underline: b.underline, fontSize: b.fontSize, color: b.color,
    checked: b.checked, imagePath: b.imagePath, url: b.url, rows: b.rows,
    id: _blockId(b), filePath: b.filePath, fileName: b.fileName,
    mimeType: b.mimeType, fileSize: b.fileSize);

  void _syncControllers() {
    final active = <String>{};
    for (final b in _blocks.where(_isText)) {
      final id = b.id!; active.add(id);
      _controllers.putIfAbsent(id, () => TextEditingController(text: b.text ?? ''));
    }
    for (final id in _controllers.keys.toList()) {
      if (!active.contains(id)) { _controllers.remove(id)?.dispose(); }
    }
  }

  void _scheduleSave() {
    _debounce?.cancel();
    setState(() { _saving = true; _saved = false; });
    _debounce = Timer(const Duration(milliseconds: 650), _save);
  }

  Future<void> _save() async {
    final note = _note;
    if (note == null) return;
    final content = NoteContent(version: '2.0', blocks: _blocks);
    try {
      final updated = await _repo.autosave(note, title: _titleCtrl.text,
        content: content, color: _color);
      _note = updated;
      if (mounted) setState(() { _saving = false; _saved = true; });
    } catch (_) {
      if (mounted) setState(() { _saving = false; _saved = false; });
      // Keep the editor usable; a subsequent autosave can retry.
    }
  }

  void _insertBlock(NoteBlock block) {
    final index = (_activeIndex + 1).clamp(0, _blocks.length).toInt();
    setState(() { _blocks.insert(index, block); _activeIndex = index; _syncControllers(); });
    _scheduleSave();
  }

  Future<void> _addImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88);
    if (x == null) return;
    final rel = await _imageService.importImage(File(x.path));
    _insertBlock(NoteBlock(type: BlockType.image, imagePath: rel, id: _uuid.v4()));
  }

  Future<void> _addFile() async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.single;
    final source = picked.path;
    if (source == null) return;
    final ext = p.extension(picked.name).toLowerCase();
    if (ext == '.txt') {
      final text = await File(source).readAsString();
      _insertBlock(NoteBlock(type: BlockType.paragraph, id: _uuid.v4(), text: text));
      return;
    }
    if (['.png', '.jpg', '.jpeg', '.webp'].contains(ext)) {
      final rel = await _imageService.importImage(File(source));
      _insertBlock(NoteBlock(type: BlockType.image, imagePath: rel, id: _uuid.v4()));
      return;
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'note_attachments'));
    await dir.create(recursive: true);
    final id = _uuid.v4();
    final safeName = p.basename(picked.name).replaceAll(RegExp(r'[^\w.\-\u0600-\u06FF]'), '_');
    final target = File(p.join(dir.path, '${id}_$safeName'));
    await File(source).copy(target.path);
    final mime = switch (ext) { '.pdf' => 'application/pdf', '.doc' => 'application/msword', '.docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', '.txt' => 'text/plain', '.png' => 'image/png', '.jpg' || '.jpeg' => 'image/jpeg', _ => 'application/octet-stream' };
    _insertBlock(NoteBlock(type: BlockType.file, id: id, filePath: target.path,
      fileName: picked.name, mimeType: mime, fileSize: await target.length()));
  }

  Future<void> _openBlockFile(NoteBlock block) async {
    if (block.filePath == null) return;
    final file = File(block.filePath!);
    if (!await file.exists()) { if (mounted) _message('فایل پیوست پیدا نشد'); return; }
    await OpenFilex.open(file.path);
  }

  void _deleteBlock(int index) {
    setState(() { _blocks.removeAt(index); if (_blocks.isEmpty) _blocks.add(_newParagraph()); _activeIndex = (_activeIndex - 1).clamp(0, _blocks.length - 1).toInt(); _syncControllers(); });
    _scheduleSave();
  }

  void _message(String value) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_note != null) { _save(); }
    _titleCtrl.dispose();
    for (final c in _controllers.values) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>(); final fa = state.locale.languageCode == 'fa';
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final status = _saving ? (fa ? 'در حال ذخیره...' : 'Saving...') : _saved ? (fa ? 'ذخیره شد' : 'Saved') : '';
    return Directionality(textDirection: fa ? TextDirection.rtl : TextDirection.ltr, child: Scaffold(
      backgroundColor: Color(_color),
      appBar: AppBar(backgroundColor: Color(_color), title: Text(status, style: const TextStyle(fontSize: 12)), actions: [
        IconButton(tooltip: fa ? 'افزودن تصویر' : 'Add image', icon: const Icon(Icons.image_outlined), onPressed: _addImage),
        IconButton(tooltip: fa ? 'پیوست فایل' : 'Attach file', icon: const Icon(Icons.attach_file), onPressed: _addFile),
        IconButton(tooltip: fa ? 'بلوک متن' : 'Text block', icon: const Icon(Icons.text_fields), onPressed: () => _insertBlock(_newParagraph())),
        IconButton(icon: const Icon(Icons.palette_outlined), onPressed: () => _pickColor()),
        PopupMenuButton<String>(onSelected: (v) async {
          if (_note == null) return;
          if (v == 'archive') { await state.toggleArchive(_note!); if (mounted) Navigator.pop(context); }
          if (v == 'delete') { await state.softDeleteNote(_note!.id); if (mounted) Navigator.pop(context); }
          if (v == 'category') await _pickCategory(state, fa);
        }, itemBuilder: (_) => [
          PopupMenuItem(value: 'category', child: Text(fa ? 'دسته‌بندی' : 'Category')),
          PopupMenuItem(value: 'archive', child: Text(fa ? 'آرشیو' : 'Archive')),
          PopupMenuItem(value: 'delete', child: Text(fa ? 'حذف' : 'Delete')),
        ]),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 4), child: TextField(controller: _titleCtrl,
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800), decoration: InputDecoration(
            hintText: fa ? 'عنوان یادداشت' : 'Note title', border: InputBorder.none, filled: false), onChanged: (_) => _scheduleSave())),
        if (_note != null) _noteTaskProgress(state, fa),
        Expanded(child: ReorderableListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
          itemCount: _blocks.length,
          onReorder: (oldIndex, newIndex) {
            setState(() { if (newIndex > oldIndex) newIndex--; final b = _blocks.removeAt(oldIndex); _blocks.insert(newIndex, b); _activeIndex = newIndex; });
            _scheduleSave();
          },
          itemBuilder: (context, index) {
            final b = _blocks[index]; final id = b.id!;
            return Container(key: ValueKey(id), margin: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .35), borderRadius: BorderRadius.circular(12)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _blockContent(b, index, fa)),
                Column(children: [IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.drag_indicator), onPressed: null),
                  IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline, size: 19), onPressed: () => _deleteBlock(index))]),
              ]));
          },
        )),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
          _tool(Icons.text_fields, fa ? 'متن' : 'Text', () => _insertBlock(_newParagraph())),
          _tool(Icons.image_outlined, fa ? 'تصویر' : 'Image', _addImage),
          _tool(Icons.attach_file, fa ? 'فایل' : 'File', _addFile),
          if (_note != null) _tool(Icons.add_task, fa ? 'وظیفه' : 'Task', () => _addLinkedTask(state, fa)),
          const Spacer(), Text(fa ? 'برای جابه‌جایی، دستگیره را بکشید' : 'Drag handle to reorder', style: const TextStyle(fontSize: 10, color: Colors.black54)),
        ]))),
      ]),
    ));
  }

  Widget _blockContent(NoteBlock b, int index, bool fa) {
    if (b.type == BlockType.image && b.imagePath != null) {
      return FutureBuilder<String>(future: _imageService.absolutePath(b.imagePath!), builder: (ctx, snap) => Padding(
        padding: const EdgeInsets.all(10), child: snap.hasData ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(snap.data!), fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 42))) : const LinearProgressIndicator()));
    }
    if (b.type == BlockType.file) return ListTile(onTap: () => _openBlockFile(b), leading: const Icon(Icons.insert_drive_file_outlined),
      title: Text(b.fileName ?? (fa ? 'فایل پیوست' : 'Attachment'), maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('${((b.fileSize ?? 0) / 1024).toStringAsFixed(1)} KB'), trailing: const Icon(Icons.open_in_new));
    final controller = _controllers.putIfAbsent(b.id!, () => TextEditingController(text: b.text ?? ''));
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), child: TextField(
      controller: controller, minLines: 1, maxLines: null, textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
      style: TextStyle(fontSize: b.type == BlockType.heading ? 19 : 16,
        fontWeight: b.type == BlockType.heading || b.bold == true ? FontWeight.w700 : FontWeight.normal,
        fontStyle: b.italic == true ? FontStyle.italic : FontStyle.normal),
      decoration: InputDecoration(border: InputBorder.none, filled: false,
        hintText: b.type == BlockType.heading ? (fa ? 'عنوان بخش' : 'Section heading') : (fa ? 'متن را اینجا بنویسید...' : 'Write here...')),
      onTap: () => _activeIndex = index,
      onChanged: (value) { _blocks[index] = NoteBlock(type: b.type, text: value, bold: b.bold,
        italic: b.italic, underline: b.underline, id: b.id); _activeIndex = index; _scheduleSave(); },
    ));
  }

  Widget _noteTaskProgress(AppState state, bool fa) {
    final linked = state.tasks.where((t) => t.noteId == _note!.id).toList();
    if (linked.isEmpty) return const SizedBox.shrink();
    final done = linked.where((t) => t.isDone).length;
    final progress = done / linked.length;
    return Padding(padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 8), child: Row(children: [
      Expanded(child: LinearProgressIndicator(value: progress, minHeight: 5, borderRadius: BorderRadius.circular(8))),
      const SizedBox(width: 10), Text(fa ? 'پیشرفت وظایف: ${(progress * 100).round()}٪' : 'Tasks: ${(progress * 100).round()}%'),
    ]));
  }

  Future<void> _addLinkedTask(AppState state, bool fa) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(fa ? 'وظیفه مرتبط با یادداشت' : 'Task linked to note'),
      content: TextField(controller: ctrl, autofocus: true, decoration: InputDecoration(labelText: fa ? 'عنوان وظیفه' : 'Task title')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(fa ? 'لغو' : 'Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(fa ? 'افزودن' : 'Add'))],
    ));
    if (ok == true && ctrl.text.trim().isNotEmpty && _note != null) {
      await state.addTask(ctrl.text.trim(), noteId: _note!.id);
      if (mounted) setState(() {});
    }
    ctrl.dispose();
  }

  Widget _tool(IconData icon, String label, VoidCallback action) => Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: OutlinedButton.icon(onPressed: action, icon: Icon(icon, size: 17), label: Text(label, style: const TextStyle(fontSize: 12))));

  Future<void> _pickColor() async {
    final c = await showModalBottomSheet<int>(context: context, builder: (ctx) => Padding(padding: const EdgeInsets.all(16), child: Wrap(spacing: 10, runSpacing: 10,
      children: AppConstants.noteColors.map((v) => InkWell(onTap: () => Navigator.pop(ctx, v), child: CircleAvatar(radius: 22, backgroundColor: Color(v), child: v == _color ? const Icon(Icons.check) : null))).toList())));
    if (c != null) { setState(() => _color = c); _scheduleSave(); }
  }

  Future<void> _pickCategory(AppState state, bool fa) async {
  final selected = await showModalBottomSheet<String?>(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(fa ? 'بدون دسته‌بندی' : 'Uncategorized'),
            onTap: () => Navigator.pop(ctx, ''),
          ),
          ...state.categories.map(
            (c) => ListTile(
              title: Text(c.name),
              onTap: () => Navigator.pop(ctx, c.id),
            ),
          ),
        ],
      ),
    ),
  );

  if (selected == null || _note == null) return;

  // جلوگیری از اجرای ذخیره خودکار زمان‌بندی‌شده
  _debounce?.cancel();

  // ذخیره عنوان و محتوای فعلی یادداشت
  await _save();

  if (!mounted || _note == null) return;

  final noteId = _note!.id;
  final categoryId = selected.isEmpty ? null : selected;

  // ذخیره دسته‌بندی انتخاب‌شده
  await state.setNoteCategory(noteId, categoryId);

  // دریافت مجدد یادداشت با دسته‌بندی جدید
  final refreshedNote = await _repo.getById(noteId);

  if (!mounted || refreshedNote == null) return;

     setState(() {
    _note = refreshedNote;
    _saved = true;
    _saving = false;
  });
  }
}
