import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../models/category.dart';
import 'note_repository.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper;
  final NoteRepository _notes;
  final _uuid = const Uuid();

  CategoryRepository({DatabaseHelper? dbHelper, NoteRepository? notes})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _notes = notes ?? NoteRepository();

  Future<List<Category>> list() async {
    final db = await _dbHelper.database;
    final rows =
        await db.query('categories', orderBy: 'sort_order ASC, name ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<Category> create(String name, {String color = '#E91E63'}) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cat = Category(
      id: _uuid.v4(),
      name: name.trim(),
      color: color,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('categories', cat.toMap());
    return cat;
  }

  Future<Category> update(Category cat) async {
    final db = await _dbHelper.database;
    final updated =
        cat.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch);
    await db.update('categories', updated.toMap(),
        where: 'id = ?', whereArgs: [cat.id]);
    return updated;
  }

  /// Deleting a category does NOT delete notes — they become uncategorized.
  Future<void> delete(String id) async {
    await _notes.clearCategoryFromNotes(id);
    final db = await _dbHelper.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
