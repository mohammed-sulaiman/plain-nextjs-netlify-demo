import 'package:family_tree/logic/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
  });

  test('arithmetic calendar stays within 2 days of Umm al-Qura (1937-2077)',
      () {
    var worst = 0;
    for (var d = DateTime(1937, 3, 14);
        d.isBefore(DateTime(2077, 11, 1));
        d = d.add(const Duration(days: 11))) {
      final u = HijriCalendar.fromDate(d);
      final t = Hijri.tabular(d)!;
      final diff = (Hijri.dayNumber(t) -
              Hijri.dayNumber(HijriDate(u.hYear, u.hMonth, u.hDay)))
          .abs();
      if (diff > worst) worst = diff;
    }
    expect(worst, lessThanOrEqualTo(2));
  });

  test('known historical dates', () {
    // 1 Muharram 1 AH = 16 July 622 (Julian) = 19 July 622 (Gregorian).
    expect(Hijri.fromGregorian(DateTime(622, 7, 19)).toString(), '1-1-1');
    expect(Hijri.fromGregorian(DateTime(622, 7, 18)), isNull);
    // 1 January 1900 ≈ 29 Sha'ban 1317.
    final h = Hijri.fromGregorian(DateTime(1900, 1, 1))!;
    expect([h.year, h.month], [1317, 8]);
    expect(h.day, inInclusiveRange(28, 30));
  });

  test('formatting never throws, for any year and every mode', () {
    for (final locale in ['ar', 'en']) {
      for (final mode in CalendarMode.values) {
        final f = DateFormatter(locale: locale, mode: mode);
        for (var y = 1; y <= 3000; y += 7) {
          final d = DateTime(y, 5, 20);
          expect(f.format(d), isNotEmpty);
          expect(f.year(d), isNotEmpty);
        }
      }
    }
    const f = DateFormatter(locale: 'ar', mode: CalendarMode.both);
    expect(f.format(DateTime(1905, 3, 14)), contains('هـ'));
    expect(f.year(DateTime(1905, 3, 14)), contains('١٣٢٣'));
  });
}
