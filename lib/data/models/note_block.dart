import 'dart:convert';

/// Versioned structured content blocks for the rich editor.
class NoteContent {
  final String version;
  final List<NoteBlock> blocks;

  const NoteContent({this.version = '1.0', this.blocks = const []});

  factory NoteContent.fromJson(Map<String, dynamic> json) {
    final rawBlocks = json['blocks'];
    final blocks = <NoteBlock>[];
    if (rawBlocks is List) {
      for (final b in rawBlocks) {
        try {
          if (b is Map<String, dynamic>) {
            blocks.add(NoteBlock.fromJson(b));
          } else if (b is Map) {
            blocks.add(NoteBlock.fromJson(Map<String, dynamic>.from(b)));
          }
        } catch (_) {
          // Corrupt block: skip, never lose whole note
          blocks.add(
              NoteBlock(type: BlockType.paragraph, text: '[بلوک آسیب‌دیده]'));
        }
      }
    }
    return NoteContent(
      version: json['version']?.toString() ?? '1.0',
      blocks: blocks,
    );
  }

  factory NoteContent.fromJsonString(String s) {
    if (s.isEmpty) return const NoteContent();
    try {
      final decoded = jsonDecode(s);
      if (decoded is Map<String, dynamic>) return NoteContent.fromJson(decoded);
      if (decoded is Map)
        return NoteContent.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {}
    // Legacy plain text fallback
    return NoteContent(blocks: [NoteBlock(type: BlockType.paragraph, text: s)]);
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'blocks': blocks.map((b) => b.toJson()).toList(),
      };

  String toJsonString() => jsonEncode(toJson());

  String toPlainText() {
    final buf = StringBuffer();
    for (final b in blocks) {
      switch (b.type) {
        case BlockType.heading:
        case BlockType.paragraph:
        case BlockType.quote:
          if (b.text != null && b.text!.isNotEmpty) buf.writeln(b.text);
          break;
        case BlockType.bullet:
        case BlockType.numbered:
          if (b.text != null) buf.writeln('• ${b.text}');
          break;
        case BlockType.checklist:
          final mark = b.checked == true ? '☑' : '☐';
          buf.writeln('$mark ${b.text ?? ''}');
          break;
        case BlockType.image:
          buf.writeln('[تصویر]');
          break;
        case BlockType.file:
          buf.writeln('[پیوست: ${b.fileName ?? 'فایل'}]');
          break;
        case BlockType.table:
          if (b.rows != null) {
            for (final row in b.rows!) {
              buf.writeln(row.join(' | '));
            }
          }
          break;
        case BlockType.link:
          buf.writeln('${b.text ?? ''} ${b.url ?? ''}'.trim());
          break;
      }
    }
    return buf.toString().trim();
  }

  NoteContent copyWith({List<NoteBlock>? blocks}) =>
      NoteContent(version: version, blocks: blocks ?? this.blocks);
}

enum BlockType {
  paragraph,
  heading,
  bullet,
  numbered,
  checklist,
  image,
  table,
  quote,
  link,
  file,
}

class NoteBlock {
  final BlockType type;
  final String? text;
  final bool? bold;
  final bool? italic;
  final bool? underline;
  final double? fontSize;
  final int? color;
  final bool? checked;
  final String? imagePath;
  final String? url;
  final List<List<String>>? rows;
  final String? id;
  final String? filePath;
  final String? fileName;
  final String? mimeType;
  final int? fileSize;

  const NoteBlock({
    required this.type,
    this.text,
    this.bold,
    this.italic,
    this.underline,
    this.fontSize,
    this.color,
    this.checked,
    this.imagePath,
    this.url,
    this.rows,
    this.id,
    this.filePath,
    this.fileName,
    this.mimeType,
    this.fileSize,
  });

  factory NoteBlock.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type']?.toString() ?? 'paragraph';
    final type = BlockType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => BlockType.paragraph,
    );
    List<List<String>>? rows;
    if (json['rows'] is List) {
      rows = (json['rows'] as List)
          .map((r) =>
              (r is List ? r.map((c) => c.toString()).toList() : <String>[]))
          .toList();
    }
    return NoteBlock(
      type: type,
      text: json['text']?.toString(),
      bold: json['bold'] as bool?,
      italic: json['italic'] as bool?,
      underline: json['underline'] as bool?,
      fontSize: (json['fontSize'] as num?)?.toDouble(),
      color: json['color'] as int?,
      checked: json['checked'] as bool?,
      imagePath: json['imagePath']?.toString(),
      url: json['url']?.toString(),
      rows: rows,
      id: json['id']?.toString(),
      filePath: json['filePath']?.toString(),
      fileName: json['fileName']?.toString(),
      mimeType: json['mimeType']?.toString(),
      fileSize: json['fileSize'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{'type': type.name};
    if (text != null) m['text'] = text;
    if (bold == true) m['bold'] = true;
    if (italic == true) m['italic'] = true;
    if (underline == true) m['underline'] = true;
    if (fontSize != null) m['fontSize'] = fontSize;
    if (color != null) m['color'] = color;
    if (checked != null) m['checked'] = checked;
    if (imagePath != null) m['imagePath'] = imagePath;
    if (url != null) m['url'] = url;
    if (rows != null) m['rows'] = rows;
    if (id != null) m['id'] = id;
    if (filePath != null) m['filePath'] = filePath;
    if (fileName != null) m['fileName'] = fileName;
    if (mimeType != null) m['mimeType'] = mimeType;
    if (fileSize != null) m['fileSize'] = fileSize;
    return m;
  }

  NoteBlock copyWith({
    String? text,
    bool? checked,
    bool? bold,
    bool? italic,
    bool? underline,
  }) =>
      NoteBlock(
        type: type,
        text: text ?? this.text,
        bold: bold ?? this.bold,
        italic: italic ?? this.italic,
        underline: underline ?? this.underline,
        fontSize: fontSize,
        color: color,
        checked: checked ?? this.checked,
        imagePath: imagePath,
        url: url,
        rows: rows,
        id: id, filePath: filePath, fileName: fileName, mimeType: mimeType, fileSize: fileSize,
      );
}
