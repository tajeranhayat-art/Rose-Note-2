import 'package:flutter_test/flutter_test.dart';
import 'package:rose_note/core/utils/persian_text.dart';
import 'package:rose_note/data/models/note_block.dart';

void main() {
  test('smoke: core utilities load', () {
    expect(PersianText.normalize('کتاب'), isNotEmpty);
    expect(const NoteContent().blocks, isEmpty);
  });
}
