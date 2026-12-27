import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';
import '../database/database_helper.dart';
import '../errors/app_exception.dart';

class BackupService {
  final DatabaseHelper _dbHelper;

  BackupService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Creates a unified .rnbak archive: db + media + manifest.
  Future<File> createBackup({String? destinationDir}) async {
    final docs = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docs.path, AppConstants.dbName);
    final dbFile = File(dbPath);
    if (!await dbFile.exists()) {
      throw const BackupException('دیتابیس یافت نشد');
    }

    // Ensure DB is flushed
    final db = await _dbHelper.database;
    await db.execute('PRAGMA wal_checkpoint(FULL)');

    final archive = Archive();
    final dbBytes = await dbFile.readAsBytes();
    archive.addFile(ArchiveFile('rose_note.db', dbBytes.length, dbBytes));

    // Media folders
    final imagesDir = Directory(p.join(docs.path, 'note_images'));
    if (await imagesDir.exists()) {
      await for (final f in imagesDir.list(recursive: true)) {
        if (f is File) {
          final rel = p.relative(f.path, from: docs.path);
          final bytes = await f.readAsBytes();
          archive.addFile(ArchiveFile(rel, bytes.length, bytes));
        }
      }
    }
    final pdfDir = Directory(p.join(docs.path, 'pdf_files'));
    if (await pdfDir.exists()) {
      await for (final f in pdfDir.list(recursive: true)) {
        if (f is File) {
          final rel = p.relative(f.path, from: docs.path);
          final bytes = await f.readAsBytes();
          archive.addFile(ArchiveFile(rel, bytes.length, bytes));
        }
      }
    }
    final attachmentsDir = Directory(p.join(docs.path, 'note_attachments'));
    if (await attachmentsDir.exists()) {
      await for (final f in attachmentsDir.list(recursive: true)) {
        if (f is File) {
          final rel = p.relative(f.path, from: docs.path);
          final bytes = await f.readAsBytes();
          archive.addFile(ArchiveFile(rel, bytes.length, bytes));
        }
      }
    }

    final manifest = {
      'app': AppConstants.appName,
      'schema_version': AppConstants.dbVersion,
      'created_at': DateTime.now().toIso8601String(),
      'db_sha256': sha256.convert(dbBytes).toString(),
    };
    final manifestBytes = utf8.encode(jsonEncode(manifest));
    archive.addFile(
        ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null)
      throw const BackupException('خطا در ساخت فایل پشتیبان');

    final outDir = destinationDir != null
        ? Directory(destinationDir)
        : await getApplicationDocumentsDirectory();
    if (!await outDir.exists()) await outDir.create(recursive: true);
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final outFile = File(p.join(outDir.path, 'rose_note_backup_$stamp.rnbak'));
    await outFile.writeAsBytes(encoded, flush: true);
    return outFile;
  }

  /// Validates backup WITHOUT touching current data.
  Future<Map<String, dynamic>> validateBackup(File file) async {
    if (!await file.exists() || await file.length() == 0) {
      throw const BackupException('فایل پشتیبان نامعتبر یا خالی است');
    }
    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    final manifestFile = archive.findFile('manifest.json');
    if (manifestFile == null) {
      throw const BackupException('manifest.json در فایل پشتیبان نیست');
    }
    final manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>))
        as Map<String, dynamic>;
    final dbEntry = archive.findFile('rose_note.db');
    if (dbEntry == null) {
      throw const BackupException('دیتابیس در فایل پشتیبان نیست');
    }
    final dbBytes = dbEntry.content as List<int>;
    final expectedHash = manifest['db_sha256']?.toString();
    if (expectedHash == null || sha256.convert(dbBytes).toString() != expectedHash) {
      throw const BackupException('اعتبارسنجی checksum دیتابیس ناموفق بود');
    }
    for (final entry in archive.files.where((f) => f.isFile)) {
      final name = entry.name.replaceAll('\\', '/');
      final normalized = p.normalize(name);
      final allowed = name == 'rose_note.db' || name == 'manifest.json' ||
          name.startsWith('note_images/') || name.startsWith('pdf_files/') ||
          name.startsWith('note_attachments/');
      if (p.isAbsolute(name) || normalized == '..' || normalized.startsWith('../') || !allowed) {
        throw const BackupException('فایل پشتیبان شامل مسیر غیرمجاز است');
      }
    }
    final schema = manifest['schema_version'];
    if (schema is int && schema > AppConstants.dbVersion) {
      throw BackupException(
          'نسخه پشتیبان ($schema) جدیدتر از برنامه (${AppConstants.dbVersion}) است');
    }
    return manifest;
  }

  /// Restore: validates first, then backs up current DB, then replaces.
  Future<void> restore(File backupFile) async {
    await validateBackup(backupFile);
    final docs = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docs.path, AppConstants.dbName);
    final db = await _dbHelper.database;
    await db.execute('PRAGMA wal_checkpoint(FULL)');
    await _dbHelper.close();

    final current = File(dbPath);
    File? safety;
    if (await current.exists()) {
      safety = File(p.join(docs.path, 'pre_restore_${DateTime.now().millisecondsSinceEpoch}.db'));
      await current.copy(safety.path);
    }

    final bytes = await backupFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    try {
      for (final file in archive.files) {
        if (!file.isFile || file.name == 'manifest.json') continue;
        final normalized = p.normalize(file.name.replaceAll('\\', '/'));
        final outPath = p.join(docs.path, normalized);
        final outFile = File(outPath);
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>, flush: true);
      }
      final walFile = File('$dbPath-wal');
      final shmFile = File('$dbPath-shm');
      if (await walFile.exists()) await walFile.delete();
      if (await shmFile.exists()) await shmFile.delete();
      await _dbHelper.reopen();
    } catch (e) {
      if (safety != null && await safety.exists()) {
        await safety.copy(dbPath);
      }
      await _dbHelper.reopen();
      throw BackupException('بازیابی ناموفق بود؛ نسخه ایمنی بازگردانی شد', e);
    }
  }

}
