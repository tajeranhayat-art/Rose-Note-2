import 'package:flutter_test/flutter_test.dart';
import 'package:rose_note/core/utils/persian_text.dart';

void main() {
  group('PersianText', () {
    test('normalizes Arabic yeh to Persian yeh', () {
      expect(PersianText.normalize('يک'), PersianText.normalize('یک'));
    });

    test('normalizes Arabic kaf to Persian kaf', () {
      expect(PersianText.normalize('كتاب'), contains('ک'));
      expect(PersianText.matches('کتاب', 'كتاب'), isTrue);
    });

    test('half-space treated as space for matching', () {
      expect(PersianText.matches('می\u200Cروم', 'می روم'), isTrue);
    });

    test('does not mutate original when checking', () {
      const original = 'يک كتاب';
      PersianText.matches(original, 'یک');
      expect(original, 'يک كتاب');
    });

    test('empty needle matches all', () {
      expect(PersianText.matches('anything', ''), isTrue);
    });
  });
}
