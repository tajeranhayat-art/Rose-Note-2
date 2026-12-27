/// Persian text normalization for search without mutating stored content.
class PersianText {
  static String normalize(String input) {
    var s = input;
    // ی variants
    s = s.replaceAll('\u064A', '\u06CC'); // Arabic yeh -> Persian yeh
    s = s.replaceAll('\u0649', '\u06CC'); // Alef maksura
    // ک variants
    s = s.replaceAll('\u0643', '\u06A9'); // Arabic kaf -> Persian kaf
    // ZWNJ / half-space normalize to space for matching
    s = s.replaceAll('\u200C', ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim().toLowerCase();
  }

  static bool matches(String haystack, String needle) {
    if (needle.isEmpty) return true;
    return normalize(haystack).contains(normalize(needle));
  }
}
