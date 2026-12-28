import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../data/models/category.dart';
import '../../../shared/widgets/note_card.dart';
import '../../calendar/calendar_screen.dart';
import '../../settings/settings_screen.dart';
import '../../tasks/tasks_screen.dart';
import 'editor_screen.dart';
import 'archive_screen.dart';
import 'trash_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openEditor({String? noteId}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditorScreen(noteId: noteId)),
    );
    if (mounted) context.read<AppState>().refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final isFa = state.locale.languageCode == 'fa';

    return Directionality(
      textDirection: isFa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: _searching
              ? TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText:
                        isFa ? 'جست‌وجو در یادداشت‌ها...' : 'Search notes...',
                    border: InputBorder.none,
                    filled: false,
                  ),
                  onChanged: state.search,
                )
              : Column(
                  children: [
                    Text(
                      isFa ? 'رز نوت' : 'ROSE NOTE',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Your Notes, Your World',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurface.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
          actions: [
            if (state.selectionMode) ...[
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                onPressed: state.selectedIds.isEmpty
                    ? null
                    : () => state.bulkArchive(),
                tooltip: isFa ? 'آرشیو' : 'Archive',
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: state.selectedIds.isEmpty
                    ? null
                    : () => state.bulkDelete(),
                tooltip: isFa ? 'حذف' : 'Delete',
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => state.toggleSelectionMode(false),
              ),
            ] else ...[
              IconButton(
                icon: Icon(_searching ? Icons.close : Icons.search),
                onPressed: () {
                  setState(() {
                    _searching = !_searching;
                    if (!_searching) {
                      _searchCtrl.clear();
                      state.search('');
                    }
                  });
                },
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  switch (v) {
                    case 'archive':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ArchiveScreen(),
                        ),
                      );
                      break;
                    case 'trash':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TrashScreen(),
                        ),
                      );
                      break;
                    case 'tasks':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TasksScreen(),
                        ),
                      );
                      break;
                    case 'calendar':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CalendarScreen(),
                        ),
                      );
                      break;
                    case 'settings':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                      break;
                    case 'select':
                      state.toggleSelectionMode(true);
                      break;
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'select',
                    child: Text(isFa ? 'انتخاب چندتایی' : 'Select'),
                  ),
                  PopupMenuItem(
                    value: 'tasks',
                    child: Text(isFa ? 'وظایف' : 'Tasks'),
                  ),
                  PopupMenuItem(
                    value: 'calendar',
                    child: Text(isFa ? 'تقویم' : 'Calendar'),
                  ),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(isFa ? 'آرشیو' : 'Archive'),
                  ),
                  PopupMenuItem(
                    value: 'trash',
                    child: Text(isFa ? 'سطل زباله' : 'Trash'),
                  ),
                  PopupMenuItem(
                    value: 'settings',
                    child: Text(isFa ? 'تنظیمات' : 'Settings'),
                  ),
                ],
              ),
            ],
          ],
        ),
        body: state.loading
            ? const Center(child: CircularProgressIndicator())
            : state.error != null
                ? Center(child: Text(state.error!))
                : Column(
                    children: [
                      _dashboard(state, isFa),

                      // Categories
                      SizedBox(
                        height: 48,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: FilterChip(
                                label: Text(
                                  isFa ? 'همه یادداشت‌ها' : 'All notes',
                                ),
                                selected: state.selectedCategoryId == null,
                                onSelected: (_) =>
                                    state.selectCategory(null),
                              ),
                            ),

                            ...state.categories.map(
                              (c) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FilterChip(
                                      label: Text(c.name),
                                      selected:
                                          state.selectedCategoryId == c.id,
                                      onSelected: (_) =>
                                          state.selectCategory(c.id),
                                      avatar: CircleAvatar(
                                        backgroundColor: Color(
                                          int.tryParse(
                                                c.color.replaceFirst(
                                                  '#',
                                                  '0xFF',
                                                ),
                                              ) ??
                                              0xFFE91E63,
                                        ),
                                        radius: 8,
                                      ),
                                    ),

                                    // Category management menu
                                    PopupMenuButton<String>(
                                      tooltip: isFa
                                          ? 'مدیریت دسته'
                                          : 'Manage category',
                                      padding: EdgeInsets.zero,
                                      icon: const Icon(
                                        Icons.more_vert,
                                        size: 19,
                                      ),
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _showEditCategory(
                                            context,
                                            state,
                                            c,
                                            isFa,
                                          );
                                        } else if (value == 'delete') {
                                          _confirmDeleteCategory(
                                            context,
                                            state,
                                            c,
                                            isFa,
                                          );
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.edit_outlined,
                                                size: 19,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                isFa
                                                    ? 'ویرایش نام'
                                                    : 'Rename',
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.delete_outline,
                                                size: 19,
                                                color: Colors.red,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                isFa ? 'حذف دسته' : 'Delete',
                                                style: const TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: ActionChip(
                                avatar: const Icon(Icons.add, size: 18),
                                label: Text(isFa ? 'دسته' : 'Category'),
                                onPressed: () =>
                                    _showAddCategory(context, state, isFa),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: _buildNotesBody(state, isFa),
                      ),
                    ],
                  ),
        floatingActionButton: state.selectionMode
            ? null
            : FloatingActionButton.extended(
                onPressed: () async {
                  final note = await state.createNote();
                  if (context.mounted) {
                    _openEditor(noteId: note.id);
                  }
                },
                icon: const Icon(Icons.add),
                label: Text(isFa ? 'یادداشت جدید' : 'New note'),
              ),
      ),
    );
  }

  // Dashboard
  Widget _dashboard(AppState state, bool fa) {
    final now = DateTime.now();
    final start =
        DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final end =
        DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;

    final today = state.tasks
        .where(
          (t) =>
              !t.isDone &&
              t.dueAt != null &&
              t.dueAt! >= start &&
              t.dueAt! < end,
        )
        .length;

    final overdue = state.tasks
        .where(
          (t) =>
              !t.isDone &&
              t.dueAt != null &&
              t.dueAt! < start,
        )
        .length;

    final done = state.tasks.where((t) => t.isDone).length;
    final total = state.tasks.length;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  fa ? 'نمای کلی' : 'Overview',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  fa
                      ? '${state.notes.length} یادداشت'
                      : '${state.notes.length} notes',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _dashMetric(fa ? 'امروز' : 'Today', today, Colors.blue),
                _dashMetric(fa ? 'عقب‌افتاده' : 'Overdue', overdue, Colors.red),
                _dashMetric(fa ? 'انجام‌شده' : 'Done', done, Colors.green),
                _dashMetric(
                  fa ? 'تکرارشونده' : 'Repeating',
                  state.recurrences.where((r) => r.isActive).length,
                  Colors.deepPurple,
                ),
              ],
            ),
            if (total > 0) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: done / total,
                minHeight: 4,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dashMetric(String label, int value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Notes body
  Widget _buildNotesBody(AppState state, bool isFa) {
    final displaying = _searching && state.searchQuery.isNotEmpty
        ? state.searchResults
        : state.notes;

    if (_searching &&
        state.searchQuery.isNotEmpty &&
        state.searchTaskResults.isNotEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        children: [
          if (state.searchTaskResults.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                isFa ? 'وظایف' : 'Tasks',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            ...state.searchTaskResults.map(
              (task) => Card(
                child: ListTile(
                  leading: Icon(
                    task.isDone
                        ? Icons.task_alt
                        : Icons.circle_outlined,
                  ),
                  title: Text(task.title),
                  subtitle: Text(
                    task.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TasksScreen(),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (displaying.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                isFa ? 'یادداشت‌ها' : 'Notes',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ...displaying.map(
            (n) => NoteCard(
              note: n,
              categoryName: null,
              onTap: () => _openEditor(noteId: n.id),
            ),
          ),
        ],
      );
    }

    if (displaying.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sticky_note_2_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              isFa ? 'هنوز یادداشتی نیست' : 'No notes yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              isFa
                  ? 'برای شروع دکمه + را بزنید'
                  : 'Tap + to create your first note',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    final catName = (String? id) {
      if (id == null) return null;
      try {
        return state.categories.firstWhere((c) => c.id == id).name;
      } catch (_) {
        return null;
      }
    };

    final isGrid = state.noteView != 'list';

    if (isGrid) {
      return MasonryGridView.count(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        crossAxisCount:
            MediaQuery.of(context).size.width > 600 ? 3 : 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        itemCount: displaying.length,
        itemBuilder: (ctx, i) {
          final n = displaying[i];
          return NoteCard(
            note: n,
            categoryName: catName(n.categoryId),
            selected: state.selectedIds.contains(n.id),
            selectionMode: state.selectionMode,
            onTap: () {
              if (state.selectionMode) {
                state.toggleSelected(n.id);
              } else {
                _openEditor(noteId: n.id);
              }
            },
            onLongPress: () {
              if (!state.selectionMode) {
                state.toggleSelectionMode(true);
              }
              state.toggleSelected(n.id);
            },
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
      itemCount: displaying.length,
      itemBuilder: (ctx, i) {
        final n = displaying[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: NoteCard(
            note: n,
            categoryName: catName(n.categoryId),
            selected: state.selectedIds.contains(n.id),
            selectionMode: state.selectionMode,
            onTap: () {
              if (state.selectionMode) {
                state.toggleSelected(n.id);
              } else {
                _openEditor(noteId: n.id);
              }
            },
            onLongPress: () {
              if (!state.selectionMode) {
                state.toggleSelectionMode(true);
              }
              state.toggleSelected(n.id);
            },
          ),
        );
      },
    );
  }

  // Add category
  Future<void> _showAddCategory(
    BuildContext context,
    AppState state,
    bool isFa,
  ) async {
    final ctrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'دسته جدید' : 'New category'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isFa ? 'نام دسته' : 'Name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isFa ? 'لغو' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isFa ? 'ایجاد' : 'Create'),
          ),
        ],
      ),
    );

    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await state.addCategory(ctrl.text.trim());
    }

    ctrl.dispose();
  }

  // Rename category
  Future<void> _showEditCategory(
    BuildContext context,
    AppState state,
    Category category,
    bool isFa,
  ) async {
    final ctrl = TextEditingController(text: category.name);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'ویرایش دسته‌بندی' : 'Rename category'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: isFa ? 'نام جدید دسته' : 'New category name',
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isFa ? 'انصراف' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isFa ? 'ذخیره تغییرات' : 'Save'),
          ),
        ],
      ),
    );

    final newName = ctrl.text.trim();
    ctrl.dispose();

    if (ok == true && newName.isNotEmpty && newName != category.name) {
      await state.updateCategory(
        category.copyWith(name: newName),
      );
    }
  }

  // Delete category
  Future<void> _confirmDeleteCategory(
    BuildContext context,
    AppState state,
    Category category,
    bool isFa,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'حذف دسته‌بندی؟' : 'Delete category?'),
        content: Text(
          isFa
              ? 'دسته «${category.name}» حذف می‌شود؛ اما یادداشت‌های داخل آن پاک نمی‌شوند و به بخش «بدون دسته‌بندی» منتقل خواهند شد. آیا مطمئن هستید؟'
              : 'The category "${category.name}" will be deleted. Its notes will be kept and moved to Uncategorized. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isFa ? 'انصراف' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isFa ? 'حذف دسته' : 'Delete'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await state.deleteCategory(category.id);
    }
  }
}
