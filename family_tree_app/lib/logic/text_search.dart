/// Arabic-aware text matching for search boxes.
library;

/// Harakat (short vowels, tanween, shadda, sukun, Quranic marks …),
/// superscript alef and tatweel (kashida).
final _diacritics = RegExp(
  '[ؐ-ًؚ-ٰٟۖ-ۭـ]',
);
final _alef = RegExp('[أإآٱ]');
final _arabicDigit = RegExp('[٠-٩]');
final _spaces = RegExp(r'\s+');

/// Folds the spelling differences people don't type consistently, so that
/// "احمد" finds "أَحْمَد", "فاطمه" finds "فاطمة" and "١٩٨٥" finds "1985":
/// drops diacritics and tatweel, unifies the alef forms (أ إ آ ٱ → ا),
/// ة → ه, ى → ي, ؤ → و, ئ → ي, Arabic-Indic digits → 0-9, lower case and
/// single spaces.
///
/// (Dart has no built-in Unicode NFC. The only decomposed Arabic letters
/// are a letter plus a combining hamza or madda (U+0653–U+0655), which the
/// diacritics rule removes, giving the same result as composing first.)
String normalizeArabic(String? text) => (text ?? '')
    .replaceAll(_diacritics, '')
    .replaceAll(_alef, 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي')
    .replaceAllMapped(
      _arabicDigit,
      (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
    )
    .toLowerCase()
    .replaceAll(_spaces, ' ')
    .trim();

/// Whether [text] contains [query], ignoring the differences
/// [normalizeArabic] folds. An empty query matches everything.
bool matchesSearch(String text, String query) =>
    normalizeArabic(text).contains(normalizeArabic(query));
