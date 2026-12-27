import 'package:flutter_test/flutter_test.dart';
import 'package:rose_note/data/models/note_block.dart';

void main() {
  group('NoteContent', () {
    test('round-trip json preserves blocks', () {
      final content = NoteContent(blocks: [
        const NoteBlock(type: BlockType.heading, text: 'عنوان', bold: true),
        const NoteBlock(type: BlockType.paragraph, text: 'متن'),
        const NoteBlock(type: BlockType.checklist, text: 'کار', checked: true),
        const NoteBlock(type: BlockType.image, imagePath: 'note_images/a.jpg', id: 'image-1'),
        const NoteBlock(type: BlockType.file, id: 'file-1', filePath: '/files/report.pdf', fileName: 'report.pdf', mimeType: 'application/pdf', fileSize: 1024),
      ]);
      final restored = NoteContent.fromJsonString(content.toJsonString());
      expect(restored.blocks.length, 5);
      expect(restored.blocks[0].type, BlockType.heading);
      expect(restored.blocks[2].checked, true);
      expect(restored.blocks[3].imagePath, 'note_images/a.jpg');
      expect(restored.blocks[4].type, BlockType.file);
      expect(restored.blocks[4].fileName, 'report.pdf');
    });

    test('corrupt block does not lose whole note', () {
      const raw =
          '{"version":"1.0","blocks":[{"type":"paragraph","text":"ok"},{"type":"unknown_xyz"},{"type":"bullet","text":"b"}]}';
      final c = NoteContent.fromJsonString(raw);
      expect(c.blocks.length, greaterThanOrEqualTo(2));
      expect(c.blocks.first.text, 'ok');
    });

    test('plain text extraction', () {
      final c = NoteContent(blocks: [
        const NoteBlock(type: BlockType.paragraph, text: 'سلام'),
        const NoteBlock(
            type: BlockType.checklist, text: 'خرید', checked: false),
      ]);
      expect(c.toPlainText(), contains('سلام'));
      expect(c.toPlainText(), contains('خرید'));
    });

    test('legacy plain string fallback', () {
      final c = NoteContent.fromJsonString('just text');
      expect(c.blocks, isNotEmpty);
      expect(c.toPlainText(), contains('just text'));
    });
  });
}
