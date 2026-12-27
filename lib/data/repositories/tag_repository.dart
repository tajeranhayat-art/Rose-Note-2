import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../models/tag.dart';

class TagRepository {
  final DatabaseHelper _dbHelper;
  final _uuid = const Uuid();

  TagRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Tag>> list() async {
    final db = await _dbHelper.database;
    final rows = await db.query('tags', orderBy: 'name ASC');
    return rows.map(Tag.fromMap).toList();
  }

  Future<Tag> create(String name, {String color = '#607D8B'}) async {
    final db = await _dbHelper.database;
    final tag = Tag(
      id: _uuid.v4(),
      name: name.trim(),
      color: color,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert('tags', tag.toMap());
    return tag;
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }
}
