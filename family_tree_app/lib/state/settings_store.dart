import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/dates.dart';
import '../logic/tree_layout.dart';

/// Fields that can be shown on each person's card in the tree view.
enum CardField {
  /// How the person is related to the focus person ("father", "aunt" …).
  relation,
  photo,
  lineage,
  age,
  birthDate,
  deathDate,
  birthPlace,
  residence,
  tribe,
  kunya,
}

class SettingsStore extends ChangeNotifier {
  static const _key = 'family_tree_settings_v1';

  /// null → follow the device language.
  Locale? locale;
  CalendarMode calendar = CalendarMode.both;
  ThemeMode themeMode = ThemeMode.system;
  Set<CardField> cardFields = {
    CardField.relation,
    CardField.photo,
    CardField.age,
    CardField.residence,
  };
  TreeScope scope = const TreeScope();

  /// Siblings and uncles/aunts are folded into one list card each in the
  /// tree; false shows the whole tree.
  bool foldGroups = true;

  /// Whether the "how to use" guide was shown on first launch.
  bool seenGuide = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final l = j['locale'] as String?;
      locale = l == null ? null : Locale(l);
      calendar = CalendarMode.values.firstWhere((c) => c.name == j['calendar'],
          orElse: () => CalendarMode.both);
      themeMode = ThemeMode.values.firstWhere((c) => c.name == j['theme'],
          orElse: () => ThemeMode.system);
      cardFields = ((j['cardFields'] as List?) ?? [])
          .map((n) => CardField.values.where((f) => f.name == n))
          .expand((e) => e)
          .toSet();
      scope = TreeScope.fromJson(
          Map<String, dynamic>.from(j['scope'] as Map? ?? {}));
      seenGuide = j['seenGuide'] as bool? ?? false;
      foldGroups = j['foldGroups'] as bool? ?? true;
      // Version 3 folds uncles and aunts into lists, so show them.
      if ((j['version'] as int? ?? 1) < 3) {
        scope = scope.copyWith(showUnclesAunts: true);
      }
      // Settings saved before version 2 predate the relation label: turn it
      // on, it's the main way to read the tree.
      if ((j['version'] as int? ?? 1) < 2) cardFields.add(CardField.relation);
    } catch (_) {}
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key,
        jsonEncode({
          'version': 3,
          'locale': locale?.languageCode,
          'calendar': calendar.name,
          'theme': themeMode.name,
          'cardFields': cardFields.map((f) => f.name).toList(),
          'seenGuide': seenGuide,
          'foldGroups': foldGroups,
          'scope': scope.toJson(),
        }));
  }

  void setLocale(Locale? l) {
    locale = l;
    _save();
  }

  void setCalendar(CalendarMode c) {
    calendar = c;
    _save();
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _save();
  }

  void toggleField(CardField f, bool on) {
    cardFields = {...cardFields};
    on ? cardFields.add(f) : cardFields.remove(f);
    _save();
  }

  void markGuideSeen() {
    if (seenGuide) return;
    seenGuide = true;
    _save();
  }

  void setFoldGroups(bool on) {
    foldGroups = on;
    _save();
  }

  void setScope(TreeScope s) {
    scope = s;
    _save();
  }
}
