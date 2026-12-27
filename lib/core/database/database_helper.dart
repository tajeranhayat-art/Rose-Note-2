import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, AppConstants.dbName);
    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color TEXT NOT NULL DEFAULT '#E91E63',
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL DEFAULT '',
        content_json TEXT NOT NULL DEFAULT '{"version":"1.0","blocks":[]}',
        plain_text TEXT NOT NULL DEFAULT '',
        color INTEGER NOT NULL DEFAULT 4294967295,
        category_id TEXT,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_locked INTEGER NOT NULL DEFAULT 0, lock_salt TEXT, lock_hash TEXT,
        deleted_at INTEGER,
        linked_date TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        color TEXT NOT NULL DEFAULT '#607D8B',
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE note_tags (
        note_id TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        PRIMARY KEY (note_id, tag_id),
        FOREIGN KEY (note_id) REFERENCES notes(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE note_images (
        id TEXT PRIMARY KEY,
        note_id TEXT NOT NULL,
        file_path TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        width INTEGER,
        height INTEGER,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (note_id) REFERENCES notes(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        due_at INTEGER,
        priority INTEGER NOT NULL DEFAULT 1,
        is_done INTEGER NOT NULL DEFAULT 0,
        note_id TEXT, parent_id TEXT, recurrence_id TEXT,
        reminder_before_minutes INTEGER NOT NULL DEFAULT 30,
        reminder_enabled INTEGER NOT NULL DEFAULT 1, completed_at INTEGER,
        created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
        FOREIGN KEY (note_id) REFERENCES notes(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE events (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        start_at INTEGER NOT NULL,
        end_at INTEGER,
        all_day INTEGER NOT NULL DEFAULT 0,
        note_id TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (note_id) REFERENCES notes(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL DEFAULT '',
        trigger_at INTEGER NOT NULL,
        task_id TEXT,
        event_id TEXT,
        note_id TEXT,
        notification_id INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
        FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE,
        FOREIGN KEY (note_id) REFERENCES notes(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE pdf_documents (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        file_path TEXT NOT NULL,
        source_path TEXT,
        file_size INTEGER NOT NULL DEFAULT 0,
        last_page INTEGER NOT NULL DEFAULT 0,
        page_count INTEGER NOT NULL DEFAULT 0,
        searchable_text TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE database_metadata (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute("""CREATE TABLE task_recurrences (
      id TEXT PRIMARY KEY, name TEXT NOT NULL, frequency TEXT NOT NULL,
      interval_value INTEGER NOT NULL DEFAULT 1, weekdays_json TEXT NOT NULL DEFAULT '[]',
      month_day INTEGER, start_at INTEGER NOT NULL, end_at INTEGER,
      max_occurrences INTEGER, is_active INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
    )""");
    await db.execute("""CREATE TABLE note_attachments (
      id TEXT PRIMARY KEY, note_id TEXT NOT NULL, block_id TEXT NOT NULL,
      file_name TEXT NOT NULL, file_path TEXT NOT NULL, mime_type TEXT NOT NULL,
      file_size INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL,
      FOREIGN KEY(note_id) REFERENCES notes(id) ON DELETE CASCADE
    )""");
    await db.execute("""CREATE TABLE task_reminder_log (
      id TEXT PRIMARY KEY, task_id TEXT NOT NULL, trigger_at INTEGER NOT NULL,
      kind TEXT NOT NULL, delivered_at INTEGER,
      FOREIGN KEY(task_id) REFERENCES tasks(id) ON DELETE CASCADE
    )""");

    // Indexes
    await db.execute(
        'CREATE INDEX idx_notes_pinned ON notes(is_pinned, is_deleted, is_archived)');
    await db
        .execute('CREATE INDEX idx_notes_updated ON notes(updated_at DESC)');
    await db.execute('CREATE INDEX idx_notes_category ON notes(category_id)');
    await db.execute(
        'CREATE INDEX idx_notes_deleted ON notes(is_deleted, deleted_at)');
    await db.execute('CREATE INDEX idx_notes_plain ON notes(plain_text)');
    await db.execute('CREATE INDEX idx_tasks_due ON tasks(due_at, is_done)');
    await db.execute('CREATE INDEX idx_tasks_parent ON tasks(parent_id)');
    await db.execute('CREATE INDEX idx_tasks_recurrence ON tasks(recurrence_id)');
    await db.execute('CREATE INDEX idx_attachments_note ON note_attachments(note_id)');
    await db.execute('CREATE INDEX idx_recurrence_active ON task_recurrences(is_active)');
    await db.execute(
        'CREATE INDEX idx_reminders_trigger ON reminders(trigger_at, is_active)');

    await db.insert('database_metadata', {
      'key': 'schema_version',
      'value': '${AppConstants.dbVersion}',
    });
    await db.insert('database_metadata', {
      'key': 'created_at',
      'value': '${DateTime.now().millisecondsSinceEpoch}',
    });

    // Seed default categories only on first create
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < AppConstants.defaultCategories.length; i++) {
      final c = AppConstants.defaultCategories[i];
      await db.insert('categories', {
        'id': 'default_cat_$i',
        'name': c['name'],
        'color': c['color'],
        'sort_order': i,
        'created_at': now,
        'updated_at': now,
      });
    }

    // Default settings
    final defaults = {
      'theme_mode': 'system',
      'locale': 'fa',
      'primary_color': '0xFFE91E63',
      'font_family': 'Vazirmatn',
      'font_scale': '1.0',
      'note_view': 'grid',
      'note_sort': 'updated_desc',
      'calendar_type': 'jalali',
      'notifications_enabled': 'true',
      'auto_backup_enabled': 'true',
    };
    for (final e in defaults.entries) {
      await db.insert('app_settings', {'key': e.key, 'value': e.value});
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Additive migrations only: existing notes, tasks and media are preserved.
    if (oldVersion < 2) {
      Future<void> addColumnIfMissing(String table, String column, String sql) async {
        final columns = await db.rawQuery('PRAGMA table_info($table)');
        if (!columns.any((c) => c['name'] == column)) {
          await db.execute('ALTER TABLE $table ADD COLUMN $column $sql');
        }
      }
      await addColumnIfMissing('tasks', 'parent_id', 'TEXT');
      await addColumnIfMissing('tasks', 'recurrence_id', 'TEXT');
      await addColumnIfMissing('tasks', 'reminder_before_minutes', 'INTEGER NOT NULL DEFAULT 30');
      await addColumnIfMissing('tasks', 'reminder_enabled', 'INTEGER NOT NULL DEFAULT 1');
      await addColumnIfMissing('tasks', 'completed_at', 'INTEGER');
      await addColumnIfMissing('notes', 'is_locked', 'INTEGER NOT NULL DEFAULT 0');
      await addColumnIfMissing('notes', 'lock_salt', 'TEXT');
      await addColumnIfMissing('notes', 'lock_hash', 'TEXT');
      await db.execute("""CREATE TABLE IF NOT EXISTS task_recurrences (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, frequency TEXT NOT NULL,
        interval_value INTEGER NOT NULL DEFAULT 1, weekdays_json TEXT NOT NULL DEFAULT '[]',
        month_day INTEGER, start_at INTEGER NOT NULL, end_at INTEGER,
        max_occurrences INTEGER, is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
      )""");
      await db.execute("""CREATE TABLE IF NOT EXISTS note_attachments (
        id TEXT PRIMARY KEY, note_id TEXT NOT NULL, block_id TEXT NOT NULL,
        file_name TEXT NOT NULL, file_path TEXT NOT NULL, mime_type TEXT NOT NULL,
        file_size INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL,
        FOREIGN KEY(note_id) REFERENCES notes(id) ON DELETE CASCADE
      )""");
      await db.execute("""CREATE TABLE IF NOT EXISTS task_reminder_log (
        id TEXT PRIMARY KEY, task_id TEXT NOT NULL, trigger_at INTEGER NOT NULL,
        kind TEXT NOT NULL, delivered_at INTEGER,
        FOREIGN KEY(task_id) REFERENCES tasks(id) ON DELETE CASCADE
      )""");
      await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_parent ON tasks(parent_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_recurrence ON tasks(recurrence_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_attachments_note ON note_attachments(note_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_recurrence_active ON task_recurrences(is_active)');
    }
    await db.insert('database_metadata', {'key': 'schema_version', 'value': '$newVersion'}, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('database_metadata', {
      'key': 'last_migration',
      'value': '$oldVersion->$newVersion@${DateTime.now().millisecondsSinceEpoch}',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }

  /// Used by backup/restore after swapping files.
  Future<void> reopen() async {
    await close();
    await database;
  }
}
