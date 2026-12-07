import 'package:family_tree/logic/text_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizeArabic folds spelling differences', () {
    expect(normalizeArabic('أَحْمَد'), 'احمد');
    expect(normalizeArabic('إبراهيم'), 'ابراهيم');
    expect(normalizeArabic('آمنة'), 'امنه');
    expect(normalizeArabic('ٱلله'), 'الله');
    expect(normalizeArabic('فاطمة'), 'فاطمه');
    expect(normalizeArabic('مصطفى'), 'مصطفي');
    expect(normalizeArabic('مؤمن'), 'مومن');
    expect(normalizeArabic('هانئ'), 'هاني');
    expect(normalizeArabic('محـــمد'), 'محمد'); // tatweel
    expect(normalizeArabic('مُحَمَّدٌ'), 'محمد'); // shadda, tanween
    expect(normalizeArabic('١٩٨٥'), '1985');
    expect(normalizeArabic('  Ahmed   AL  Hasani '), 'ahmed al hasani');
    expect(normalizeArabic(null), '');
    // Decomposed hamza (letter + combining mark) gives the same result.
    expect(normalizeArabic('أحمد'), 'احمد');
    expect(normalizeArabic('ؤ'), normalizeArabic('ؤ'));
  });

  test('matchesSearch', () {
    expect(matchesSearch('أحمد بن محمد الحسني', 'احمد الحسني'), isFalse);
    expect(matchesSearch('أحمد بن محمد الحسني', 'احمد بن'), isTrue);
    expect(matchesSearch('خديجة الشامي', 'خديجه'), isTrue);
    expect(matchesSearch('مولود 1985', '١٩٨٥'), isTrue);
    expect(matchesSearch('anything', '  '), isTrue);
  });
}
