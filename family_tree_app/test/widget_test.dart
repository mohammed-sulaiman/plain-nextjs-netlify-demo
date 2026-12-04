import 'package:family_tree/data/repository.dart';
import 'package:family_tree/data/sample_data.dart';
import 'package:family_tree/main.dart';
import 'package:family_tree/state/account.dart';
import 'package:family_tree/state/settings_store.dart';
import 'package:family_tree/state/tree_store.dart';
import 'package:family_tree/logic/dates.dart';
import 'package:family_tree/ui/screens/home_screen.dart';
import 'package:family_tree/ui/screens/person_detail_screen.dart';
import 'package:family_tree/ui/widgets/person_widgets.dart';
import 'package:provider/provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<TreeStore> pumpApp(WidgetTester tester,
    {Locale locale = const Locale('ar'),
    bool sample = false,
    bool seenGuide = true,
    bool foldGroups = true}) async {
  SharedPreferences.setMockInitialValues({});
  final settings = SettingsStore()
    ..locale = locale
    ..seenGuide = seenGuide
    ..foldGroups = foldGroups;
  final store = TreeStore(LocalTreeRepository());
  final account = AccountController(store);
  await tester.runAsync(() async {
    await account.init();
    if (sample) await store.replaceAll(sampleFamily());
  });
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(FamilyTreeApp(settings: settings, store: store, account: account));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  testWidgets('empty state renders', (tester) async {
    await pumpApp(tester);
    expect(find.text('ابدأ شجرة عائلتك'), findsOneWidget);
  });

  testWidgets('tree renders with sample family in both languages', (tester) async {
    for (final loc in const [Locale('ar'), Locale('en')]) {
      final store = await pumpApp(tester, locale: loc, sample: true);
      expect(store.data.persons.isNotEmpty, isTrue);
      expect(find.text('أحمد الحسني').evaluate().isNotEmpty || find.textContaining('أحمد').evaluate().isNotEmpty, isTrue);
    }
  });

  testWidgets('screens open without errors', (tester) async {
    final store = await pumpApp(tester, sample: true);
    final ahmed = store.data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
    store.setFocus(ahmed.id);
    await tester.pumpAndSettle();

    // Tapping the focus person's card opens their details directly.
    await tester.tap(find.text('أحمد الحسني').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('الخط الزمني'), 300,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('الخط الزمني'), findsOneWidget);
    expect(find.textContaining('الزواج من ليلى'), findsOneWidget);

    // Edit screen.
    await tester.tap(find.byTooltip('تعديل'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل الشخص'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    // Relationship calculator.
    await tester.tap(find.byTooltip('حاسبة القرابة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الشخص الثاني'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'سالم');
    await tester.pumpAndSettle();
    await tester.tap(find.text('سالم الحسني').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('ابن العم'), findsWidgets);
    expect(find.text('12.5%'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    // Display options and settings.
    await tester.tap(find.byTooltip('خيارات العرض'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('النسب'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<dynamic>).evaluate().isEmpty
        ? find.byIcon(Icons.more_vert)
        : find.byType(PopupMenuButton<dynamic>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('التقويم'), findsOneWidget);
  });

  testWidgets('first launch shows the guide, which can switch language',
      (tester) async {
    await pumpApp(tester, seenGuide: false);
    expect(find.text('كيف تقرأ شجرة عائلتك'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('How to read your family tree'), findsOneWidget);
    await tester.ensureVisible(find.text('Got it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('How to read your family tree'), findsNothing);
    // It can be reopened from the help button.
    await tester.tap(find.byTooltip('How to use'));
    await tester.pumpAndSettle();
    expect(find.text('How to read your family tree'), findsOneWidget);
  });

  testWidgets('cards show the relation to the focus person', (tester) async {
    final store = await pumpApp(tester, sample: true, foldGroups: false);
    final ahmed =
        store.data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
    store.setFocus(ahmed.id);
    await tester.pumpAndSettle();
    for (final label in [
      'المحور',
      'الأب',
      'الأم',
      'الجد من جهة الأب',
      'الجدة من جهة الأب',
      'زوجة الجد من جهة الأب',
      'والد الجد من جهة الأب',
      'الأخت الشقيقة',
      'الأخ الشقيق',
      'الزوجة',
      'الابن',
      'الابنة',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    // Changing the focus recomputes every label.
    final mohammed =
        store.data.persons.values.firstWhere((p) => p.givenName == 'محمد');
    store.setFocus(mohammed.id);
    await tester.pumpAndSettle();
    expect(find.text('الحفيد'), findsOneWidget); // Yousef, Ahmed's son
    expect(find.text('الحفيدة'), findsOneWidget); // Nour
  });

  testWidgets('tap makes a person the focus; back returns; focus tap opens details',
      (tester) async {
    final store = await pumpApp(tester, sample: true);
    final ahmed =
        store.data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
    store.setFocus(ahmed.id, remember: false);
    await tester.pumpAndSettle();
    expect(find.byTooltip('الرجوع إلى الشخص السابق'), findsNothing);

    // One tap on Ahmed's father makes him the focus.
    await tester.tap(find.text('محمد الحسني').first);
    await tester.pumpAndSettle();
    final mohammed =
        store.data.persons.values.firstWhere((p) => p.givenName == 'محمد');
    expect(store.focusId, mohammed.id);
    expect(find.text('المحور: محمد الحسني'), findsOneWidget);
    expect(find.text('الحفيد'), findsOneWidget);

    // The back button returns to the previous focus.
    await tester.tap(find.byTooltip('الرجوع إلى الشخص السابق'));
    await tester.pumpAndSettle();
    expect(store.focusId, ahmed.id);

    // So does the phone's / browser's back button.
    await tester.tap(find.text('محمد الحسني').first);
    await tester.pumpAndSettle();
    expect(store.focusId, mohammed.id);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(store.focusId, ahmed.id);

    // The whole-tree button is always available.
    await tester.tap(find.byTooltip('عرض الشجرة كاملة'));
    await tester.pumpAndSettle();

    // A second tap on the focus card opens the details page.
    await tester.tap(find.text('أحمد الحسني').first);
    await tester.pumpAndSettle();
    expect(find.text('المعلومات الأساسية'), findsOneWidget);
  });

  testWidgets('people who married into the family get a different frame',
      (tester) async {
    final store = await pumpApp(tester, sample: true, foldGroups: false);
    final ahmed =
        store.data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
    store.setFocus(ahmed.id);
    await tester.pumpAndSettle();
    bool framed(String name) => tester
        .widget<PersonCard>(find.ancestor(
            of: find.text(name).first, matching: find.byType(PersonCard)))
        .marriedIn;
    expect(framed('ليلى النابلسي'), isTrue);
    expect(framed('خديجة الشامي'), isTrue);
    expect(framed('عائشة الحلبي'), isTrue);
    expect(framed('محمد الحسني'), isFalse);
    expect(framed('مريم الحسني'), isFalse);
  });

  testWidgets('every person\'s details open in every calendar mode',
      (tester) async {
    for (final mode in CalendarMode.values) {
      final store = await pumpApp(tester, sample: true);
      final settings = tester
          .element(find.byType(HomeScreen))
          .read<SettingsStore>()
        ..cardFields = CardField.values.toSet();
      settings.setCalendar(mode);
      await tester.pumpAndSettle();
      for (final p in store.data.persons.values.toList()) {
        // The tree with every card field, focused on this person.
        store.setFocus(p.id);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'tree ${p.givenName}');
        // Their details page, scrolled to the end (timeline).
        Navigator.of(tester.element(find.byType(HomeScreen))).push(
            MaterialPageRoute(
                builder: (_) => PersonDetailScreen(personId: p.id)));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'details ${p.givenName} ($mode)');
        expect(find.text('الخط الزمني'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('the demo family can be removed, keeping the user\'s people',
      (tester) async {
    final store = await pumpApp(tester, sample: true);
    expect(find.text('حذف العائلة التجريبية'), findsOneWidget); // banner

    // The user adds their own (unlinked) person with the + button.
    await tester.tap(find.text('إضافة شخص'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'جدي');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    final mine = store.data.persons.values.firstWhere((p) => p.givenName == 'جدي');
    expect(store.focusId, mine.id, reason: 'a new person is shown at once');

    await tester.tap(find.text('حذف العائلة التجريبية'));
    await tester.pumpAndSettle();
    expect(find.textContaining('سيبقى الشخص الذي أضفته بنفسك'), findsOneWidget);
    await tester.tap(find.text('حذف العائلة التجريبية').last);
    await tester.pumpAndSettle();

    expect(store.data.persons.keys, [mine.id]);
    expect(store.data.unions, isEmpty);
    expect(store.focusId, mine.id);
    expect(find.text('حذف العائلة التجريبية'), findsNothing); // banner gone
  });

  testWidgets('start a new tree deletes everything after confirmation',
      (tester) async {
    final store = await pumpApp(tester, sample: true);
    await tester.tap(find.byType(PopupMenuButton<dynamic>).evaluate().isEmpty
        ? find.byIcon(Icons.more_vert)
        : find.byType(PopupMenuButton<dynamic>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بدء شجرة جديدة (حذف الكل)'));
    await tester.pumpAndSettle();
    // Cancel keeps everything.
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(store.data.persons, isNotEmpty);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بدء شجرة جديدة (حذف الكل)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الكل'));
    await tester.pumpAndSettle();
    expect(store.data.persons, isEmpty);
    expect(find.text('ابدأ شجرة عائلتك'), findsOneWidget);
  });

  testWidgets('extra focus people show their families in one tree',
      (tester) async {
    final store = await pumpApp(tester, sample: true);
    final ahmed =
        store.data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
    store.setFocus(ahmed.id, remember: false);
    await tester.pumpAndSettle();
    expect(find.text('سالم الحسني'), findsNothing);

    // + next to the focus bar -> pick Salem (a cousin).
    await tester.tap(find.byTooltip('إضافة محور آخر'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'سالم');
    await tester.pumpAndSettle();
    await tester.tap(find.text('سالم الحسني').last);
    await tester.pumpAndSettle();

    final salem =
        store.data.persons.values.firstWhere((p) => p.givenName == 'سالم');
    expect(store.extraFocus, {salem.id});
    expect(store.focusId, ahmed.id, reason: 'the main focus stays');
    expect(find.text('محور إضافي واحد'), findsOneWidget);
    // Salem and his parents are now in the tree, labelled relative to Ahmed.
    expect(find.text('سالم الحسني'), findsOneWidget);
    expect(find.text('عمر الحسني'), findsOneWidget);
    expect(find.text('ابن العم'), findsOneWidget);
    final card = tester.widget<PersonCard>(find.ancestor(
        of: find.text('سالم الحسني'), matching: find.byType(PersonCard)));
    expect(card.isExtraFocus, isTrue);

    // Removing the extra focus people returns to the single-focus tree.
    await tester.tap(find.byTooltip('إزالة المحاور الإضافية'));
    await tester.pumpAndSettle();
    expect(store.extraFocus, isEmpty);
    expect(find.text('سالم الحسني'), findsNothing);
  });
}
