import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ImageService {
  final _uuid = const Uuid();

  Future<Directory> _imagesDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'note_images'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Copies an external image into app internal storage. Returns relative path.
  Future<String> importImage(File source) async {
    final dir = await _imagesDir();
    final ext =
        p.extension(source.path).isEmpty ? '.jpg' : p.extension(source.path);
    final name = '${_uuid.v4()}$ext';
    final dest = File(p.join(dir.path, name));
    await source.copy(dest.path);
    return p.join('note_images', name);
  }

  Future<String> absolutePath(String relative) async {
    final docs = await getApplicationDocumentsDirectory();
    return p.join(docs.path, relative);
  }

  Future<void> deleteImage(String relative) async {
    final abs = await absolutePath(relative);
    final f = File(abs);
    if (await f.exists()) await f.delete();
  }
}
