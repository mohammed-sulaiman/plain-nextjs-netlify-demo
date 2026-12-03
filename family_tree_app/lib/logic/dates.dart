import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';

/// Which calendar(s) to show dates in.
enum CalendarMode { gregorian, hijri, both }

/// A Hijri (Islamic) date.
class HijriDate {
  final int year;
  final int month; // 1–12
  final int day;
  const HijriDate(this.year, this.month, this.day);

  @override
  String toString() => '$year-$month-$day';
}

/// Gregorian → Hijri conversion for any date from 622 CE onwards.
///
/// Between 1937 and 2077 it uses the `hijri` package (the official Umm
/// al-Qura calendar). That package throws outside this range, so other
/// dates use the standard arithmetic (tabular) Islamic calendar, which is
/// within a day or two of the observed calendar. Family trees routinely hold
/// dates outside 1937–2077, so this must never throw.
class Hijri {
  static final _ummAlQuraStart = DateTime(1937, 3, 14);
  static final _ummAlQuraEnd = DateTime(2077, 11, 16);

  /// The Julian Day Number of 1 Muharram 1 AH (16 July 622, Julian).
  static const _epoch = 1948440;

  /// Returns null for dates before the start of the Hijri calendar.
  static HijriDate? fromGregorian(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    if (!d.isBefore(_ummAlQuraStart) && !d.isAfter(_ummAlQuraEnd)) {
      try {
        final h = HijriCalendar.fromDate(d);
        return HijriDate(h.hYear, h.hMonth, h.hDay);
      } catch (_) {
        // Fall through to the arithmetic calendar.
      }
    }
    return tabular(d);
  }

  /// Arithmetic Islamic calendar (30-year cycle, leap years 2, 5, 7, 10, 13,
  /// 16, 18, 21, 24, 26, 29).
  static HijriDate? tabular(DateTime d) {
    final jdn = _julianDayNumber(d.year, d.month, d.day);
    if (jdn < _epoch) return null;
    final year = (30 * (jdn - _epoch) + 10646) ~/ 10631;
    var month = 12;
    for (var m = 1; m <= 12; m++) {
      if (jdn < _islamicToJdn(year, m, 1)) {
        month = m - 1;
        break;
      }
    }
    if (month < 1) month = 1;
    final day = jdn - _islamicToJdn(year, month, 1) + 1;
    return HijriDate(year, month, day);
  }

  /// Day number of a Hijri date on the tabular calendar (for comparisons).
  static int dayNumber(HijriDate h) => _islamicToJdn(h.year, h.month, h.day);

  static int _islamicToJdn(int y, int m, int d) =>
      d +
      (29.5 * (m - 1)).ceil() +
      (y - 1) * 354 +
      (3 + 11 * y) ~/ 30 +
      _epoch -
      1;

  /// Julian Day Number of a (proleptic) Gregorian date.
  static int _julianDayNumber(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        (153 * m + 2) ~/ 5 +
        365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 -
        32045;
  }
}

class DateFormatter {
  final String locale;
  final CalendarMode mode;

  const DateFormatter({required this.locale, required this.mode});

  static const _monthsAr = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];
  static const _monthsEn = [
    'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula',
    'Jumada al-Akhirah', 'Rajab', 'Shaban', 'Ramadan', 'Shawwal',
    'Dhu al-Qadah', 'Dhu al-Hijjah',
  ];

  bool get _ar => locale == 'ar';

  String _digits(int n) {
    final s = '$n';
    if (!_ar) return s;
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    return s.split('').map((c) => eastern[c.codeUnitAt(0) - 48]).join();
  }

  String get _suffix => _ar ? ' هـ' : ' AH';

  String gregorian(DateTime d) {
    try {
      return DateFormat.yMMMd(locale).format(d);
    } catch (_) {
      return '${d.year}-${d.month}-${d.day}';
    }
  }

  /// Empty for dates before the Hijri calendar starts.
  String hijri(DateTime d) {
    final h = Hijri.fromGregorian(d);
    if (h == null) return '';
    final month = (_ar ? _monthsAr : _monthsEn)[h.month - 1];
    return '${_digits(h.day)} $month ${_digits(h.year)}$_suffix';
  }

  String format(DateTime? d) {
    if (d == null) return '';
    switch (mode) {
      case CalendarMode.gregorian:
        return gregorian(d);
      case CalendarMode.hijri:
        final h = hijri(d);
        return h.isEmpty ? gregorian(d) : h;
      case CalendarMode.both:
        final h = hijri(d);
        return h.isEmpty ? gregorian(d) : '${gregorian(d)} • $h';
    }
  }

  /// Year only, in the selected calendar (used on compact tree cards).
  String year(DateTime? d) {
    if (d == null) return '';
    final g = '${d.year}';
    if (mode == CalendarMode.gregorian) return g;
    final h = Hijri.fromGregorian(d);
    if (h == null) return g;
    final hs = '${_digits(h.year)}$_suffix';
    return mode == CalendarMode.hijri ? hs : '$g / $hs';
  }
}
