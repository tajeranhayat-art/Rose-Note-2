import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/persian_text.dart';
import '../models/note.dart';
import '../models/note_block.dart';

class NoteRepository {
  final DatabaseHelper _dbHelper;
  final _uuid = const Uuid();

  NoteRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<String>> _tagIdsFor(Database db, String noteId) async {
    final rows =
        await db.query('note_tags', where: 'note_id = ?', whereArgs: [noteId]);
    return rows.map((r) => r['tag_id'] as String).toList();
  }

  Future<Note> create({
    String title = '',
    NoteContent? content,
    int color = 0xFFFFFFFF,
    String? categoryId,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final c = content ??
        const NoteContent(
            blocks: [NoteBlock(type: BlockType.paragraph, text: '')]);
    final note = Note(
      id: _uuid.v4(),
      title: title,
      content: c,
      plainText: c.toPlainText(),
      color: color,
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('notes', note.toMap());
    return note;
  }

  Future<Note?> getById(String id) async {
    final db = await _dbHelper.database;
    final rows =
        await db.query('notes', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final tags = await _tagIdsFor(db, id);
    return Note.fromMap(rows.first, tagIds: tags);
  }

  Future<List<Note>> list({
    bool archived = false,
    bool deleted = false,
    String? categoryId,
    bool? pinnedOnly,
    String sort = 'updated_desc',
  }) async {
    final db = await _dbHelper.database;
    final where = <String>['is_archived = ?', 'is_deleted = ?'];
    final args = <Object?>[archived ? 1 : 0, deleted ? 1 : 0];
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    if (pinnedOnly == true) {
      where.add('is_pinned = 1');
    }
    String orderBy;
    switch (sort) {
      case 'updated_asc':
        orderBy = 'updated_at ASC';
        break;
      case 'created_desc':
        orderBy = 'created_at DESC';
        break;
      case 'title_asc':
        orderBy = 'title COLLATE NOCASE ASC';
        break;
      case 'pinned_first':
        orderBy = 'is_pinned DESC, updated_at DESC';
        break;
      default:
        orderBy = 'is_pinned DESC, updated_at DESC';
    }
    final rows = await db.query(
      'notes',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: orderBy,
    );
    final result = <Note>[];
    for (final r in rows) {
      final id = r['id'] as String;
      final tags = await _tagIdsFor(db, id);
      result.add(Note.fromMap(r, tagIds: tags));
    }
    return result;
  }

  Future<Note> update(Note note) async {
    final db = await _dbHelper.database;
    final updated =
        note.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch);
    await db.update('notes', updated.toMap(),
        where: 'id = ?', whereArgs: [note.id]);
    return updated;
  }

  /// Autosave: only writes if content actually changed.
  Future<Note> autosave(Note note,
      {String? title, NoteContent? content, int? color}) async {
    final next = note.copyWith(
      title: title,
      content: content,
      color: color,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    final db = await _dbHelper.database;
    await db
        .update('notes', next.toMap(), where: 'id = ?', whereArgs: [note.id]);
    return next;
  }

  Future<void> softDelete(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'is_deleted': 1,
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restore(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'is_deleted': 0,
        'deleted_at': null,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> permanentDelete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> emptyTrash() async {
    final db = await _dbHelper.database;
    await db.delete('notes', where: 'is_deleted = 1');
  }

  Future<void> setArchived(String id, bool archived) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'is_archived': archived ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setPinned(String id, bool pinned) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'is_pinned': pinned ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setColor(String id, int color) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {'color': color, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setCategory(String id, String? categoryId) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'category_id': categoryId,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setTags(String noteId, List<String> tagIds) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('note_tags', where: 'note_id = ?', whereArgs: [noteId]);
      for (final t in tagIds) {
        await txn.insert('note_tags', {'note_id': noteId, 'tag_id': t});
      }
    });
  }

  Future<List<Note>> search(String query,
      {bool includeArchived = false}) async {
    if (query.trim().isEmpty) return [];
    final db = await _dbHelper.database;
    final where = includeArchived
        ? 'is_deleted = 0'
        : 'is_deleted = 0 AND is_archived = 0';
    final rows = await db.query('notes', where: '$where AND is_locked = 0', orderBy: 'updated_at DESC');
    final result = <Note>[];
    for (final r in rows) {
      final title = r['title'] as String? ?? '';
      final plain = r['plain_text'] as String? ?? '';
      var matched = PersianText.matches(title, query) || PersianText.matches(plain, query);
      final categoryId = r['category_id'] as String?;
      if (!matched && categoryId != null) {
        final categories = await db.query('categories', columns: ['name'], where: 'id = ?', whereArgs: [categoryId], limit: 1);
        if (categories.isNotEmpty) matched = PersianText.matches(categories.first['name'] as String? ?? '', query);
      }
      final tags = await _tagIdsFor(db, r['id'] as String);
      if (!matched && tags.isNotEmpty) {
        final tagRows = await db.query('tags', columns: ['name'], where: 'id IN (${List.filled(tags.length, '?').join(',')})', whereArgs: tags);
        matched = tagRows.any((tag) => PersianText.matches(tag['name'] as String? ?? '', query));
      }
      if (matched) result.add(Note.fromMap(r, tagIds: tags));
    }
    return result;
  }

  Future<int> purgeExpiredTrash({int retentionDays = 30}) async {
    final db = await _dbHelper.database;
    final cutoff = DateTime.now().subtract(Duration(days: retentionDays)).millisecondsSinceEpoch;
    return db.delete('notes', where: 'is_deleted = 1 AND deleted_at IS NOT NULL AND deleted_at < ?', whereArgs: [cutoff]);
  }

  Future<void> bulkSoftDelete(List<String> ids) async {
    for (final id in ids) {
      await softDelete(id);
    }
  }

  Future<void> bulkArchive(List<String> ids, bool archived) async {
    for (final id in ids) {
      await setArchived(id, archived);
    }
  }

  Future<void> clearCategoryFromNotes(String categoryId) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'category_id': null,
        'updated_at': DateTime.now().millisecondsSinceEpoch
      },
      where: 'category_id = ?',
      whereArgs: [categoryId],
    );
  }
}
