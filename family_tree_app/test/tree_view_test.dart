import 'package:family_tree/data/repository.dart';
import 'package:family_tree/data/sample_data.dart';
import 'package:family_tree/main.dart';
import 'package:family_tree/state/account.dart';
import 'package:family_tree/state/settings_store.dart';
import 'package:family_tree/state/tree_store.dart';
import 'package:family_tree/ui/widgets/family_lists.dart';
import 'package:family_tree/ui/widgets/person_widgets.dart';
import 'package:family_tree/ui/widgets/tree_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phone-sized app with the sample family, focused on Ahmed.
Future<TreeStore> pumpPhone(WidgetTester tester,
    {Size size = const Size(390, 844)}) async {
  SharedPreferences.setMockInitialValues({});
  final settings = SettingsStore()
    ..locale = const Locale('ar')
    ..seenGuide = true;
  final store = TreeStore(LocalTreeRepository());
  final account = AccountController(store);
  await tester.runAsync(() async {
    await account.init();
    await store.replaceAll(sampleFamily());
  });
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      FamilyTreeApp(settings: settings, store: store, account: account));
  await tester.pumpAndSettle();
  final ahmed =
      store.data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
  store.setFocus(ahmed.id, remember: false);
  await tester.pumpAndSettle();
  return store;
}

void main() {
  testWidgets('changing the focus keeps the zoom level', (tester) async {
    await pumpPhone(tester);
    final view = tester.state<FamilyTreeViewState>(find.byType(FamilyTreeView));
    final before = view.currentScale;
    expect(before, lessThan(1), reason: 'a phone starts zoomed out');

    await tester.tap(find.text('محمد الحسني').first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(view.currentScale, closeTo(before, 1e-6));
  });

  testWidgets('mouse wheel scrolls the tree instead of zooming',
      (tester) async {
    await pumpPhone(tester);
    final view = tester.state<FamilyTreeViewState>(find.byType(FamilyTreeView));
    final scale = view.currentScale;
    final start = view.currentTranslation;

    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    final center = tester.getCenter(find.byType(FamilyTreeView));
    await tester.sendEventToBinding(mouse.hover(center));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pump();

    expect(view.currentScale, closeTo(scale, 1e-6));
    expect(view.currentTranslation.dy, lessThan(start.dy));
    expect(view.currentTranslation.dx, closeTo(start.dx, 1e-6));
  });

  testWidgets('on phones the tools fold away and two actions move to the menu',
      (tester) async {
    await pumpPhone(tester);
    // Folded by default: only the toggle is shown.
    expect(find.byTooltip('عرض الشجرة كاملة'), findsNothing);
    expect(find.byTooltip('إظهار أزرار التكبير'), findsOneWidget);
    await tester.tap(find.byTooltip('إظهار أزرار التكبير'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('عرض الشجرة كاملة'), findsOneWidget);
    await tester.tap(find.byTooltip('إخفاء أزرار التكبير'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('عرض الشجرة كاملة'), findsNothing);

    // Relationship calculator and map are in the ⋮ menu, not the bar.
    expect(find.byTooltip('حاسبة القرابة'), findsNothing);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text('حاسبة القرابة'), findsOneWidget);
    expect(find.text('خريطة العائلة'), findsOneWidget);
  });

  testWidgets('pinch with two fingers zooms (and the zoom stays valid)',
      (tester) async {
    await pumpPhone(tester);
    final view = tester.state<FamilyTreeViewState>(find.byType(FamilyTreeView));
    final before = view.currentScale;
    final c = tester.getCenter(find.byType(FamilyTreeView));
    final f1 = await tester.startGesture(c - const Offset(40, 0), pointer: 7);
    final f2 = await tester.startGesture(c + const Offset(40, 0), pointer: 8);
    await tester.pump();
    // Spread the fingers quickly, then lift (a fling with scale velocity).
    for (var i = 1; i <= 6; i++) {
      await f1.moveBy(const Offset(-20, 0), timeStamp: Duration(milliseconds: 16 * i));
      await f2.moveBy(const Offset(20, 0), timeStamp: Duration(milliseconds: 16 * i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await f1.up();
    await f2.up();
    await tester.pumpAndSettle();
    final after = view.currentScale;
    expect(after.isFinite, isTrue, reason: 'scale must stay a number');
    expect(after, greaterThan(before * 1.3));
    expect(view.currentTranslation.dx.isFinite, isTrue);
  });

  testWidgets('"tree only" hides the bars and buttons; Back brings them back',
      (tester) async {
    await pumpPhone(tester);
    expect(find.byType(AppBar), findsOneWidget);
    await tester.tap(find.byTooltip('الشجرة فقط (إخفاء الأزرار)'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.textContaining('المحور:'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byTooltip('إظهار أزرار التكبير'), findsNothing);
    expect(find.byTooltip('إظهار الأزرار'), findsOneWidget);

    // The phone's Back button leaves "tree only" first.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.textContaining('المحور:'), findsOneWidget);
  });

  testWidgets('a phone in landscape gets the compact layout too',
      (tester) async {
    await pumpPhone(tester, size: const Size(844, 390));
    expect(find.byTooltip('عرض الشجرة كاملة'), findsNothing); // tools folded
    expect(find.byTooltip('حاسبة القرابة'), findsNothing); // in the menu
    expect(find.text('اضغط على المحور لعرض التفاصيل'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('groups too large for the screen are list cards in the tree',
      (tester) async {
    final store = await pumpPhone(tester);
    // On a phone: the uncles and aunts (with spouses, 5 cards) are folded;
    // the two siblings and two children fit and stay cards.
    expect(find.byType(GroupListCard), findsOneWidget);
    expect(find.text('الأعمام والعمات'), findsOneWidget);
    expect(find.text('مريم الحسني'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(GroupListCard), matching: find.text('مريم الحسني')),
        findsNothing);
    // Folded uncles are names in the list, not cards.
    expect(
        find.descendant(
            of: find.byType(GroupListCard), matching: find.text('عمر الحسني')),
        findsOneWidget);

    // A name opens that person's details.
    await tester.ensureVisible(find.text('عمر الحسني'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عمر الحسني'));
    await tester.pumpAndSettle();
    expect(find.byType(FamilyTreeView), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Open the uncles: their full cards in one box, the list is gone.
    final card = find.ancestor(
        of: find.text('الأعمام والعمات'), matching: find.byType(GroupListCard));
    await tester.tap(
        find.descendant(of: card, matching: find.byTooltip('عرض البطاقات')),
        warnIfMissed: false);
    await tester.pumpAndSettle();
    final box = find.byType(GroupBoxCard);
    expect(box, findsOneWidget);
    expect(find.byType(GroupListCard), findsNothing);
    expect(
        find.descendant(of: box, matching: find.byType(PersonCard)),
        findsNWidgets(3));
    expect(find.descendant(of: box, matching: find.text('عمر الحسني')),
        findsOneWidget);
    // No fold-back chips over the tree; the box has its own button.
    expect(find.byType(ActionChip), findsNothing);
    await tester.ensureVisible(
        find.descendant(of: box, matching: find.text('قائمة')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: box, matching: find.text('قائمة')));
    await tester.pumpAndSettle();
    expect(store.expandedGroups, isEmpty);
    expect(find.byType(GroupBoxCard), findsNothing);

    // The top bar button expands the whole tree.
    await tester.tap(find.byTooltip('توسيع كامل الشجرة'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupListCard), findsNothing);
    await tester.tap(find.byTooltip('اختصار الفئات الكبيرة في قوائم'));
    await tester.pumpAndSettle();
    expect(find.byType(GroupListCard), findsOneWidget);

    // Ali's four children (three with spouses) don't fit: one list card.
    final ali =
        store.data.persons.values.firstWhere((p) => p.givenName == 'علي');
    store.setFocus(ali.id);
    await tester.pumpAndSettle();
    final children = find.ancestor(
        of: find.text('الأبناء'), matching: find.byType(GroupListCard));
    expect(children, findsOneWidget);
    expect(find.descendant(of: children, matching: find.text('عمر الحسني')),
        findsOneWidget);
  });

  testWidgets('search ignores hamza, taa marbuta and diacritics',
      (tester) async {
    final store = await pumpPhone(tester);
    await tester.tap(find.byTooltip('البحث عن شخص'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'خديجه الشامي');
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(
        find.descendant(of: dialog, matching: find.text('خديجة الشامي')),
        findsWidgets);
    await tester.enterText(find.byType(TextField).last, 'احمد بن محمد');
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: dialog, matching: find.text('أحمد الحسني')),
        findsWidgets);
    await tester.enterText(find.byType(TextField).last, '١٩٨٥');
    await tester.pumpAndSettle();
    await tester.tap(
        find.descendant(of: dialog, matching: find.text('أحمد الحسني')).first);
    await tester.pumpAndSettle();
    expect(store.data[store.focusId!]!.givenName, 'أحمد');
  });

  testWidgets('search ignores hamza, taa marbuta and diacritics',
      (tester) async {
    final store = await pumpPhone(tester);
    await tester.tap(find.byTooltip('البحث عن شخص'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'خديجه الشامي');
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(
        find.descendant(of: dialog, matching: find.text('خديجة الشامي')),
        findsWidgets);
    await tester.enterText(find.byType(TextField).last, 'احمد بن محمد');
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: dialog, matching: find.text('أحمد الحسني')),
        findsWidgets);
    await tester.enterText(find.byType(TextField).last, '١٩٨٥');
    await tester.pumpAndSettle();
    await tester.tap(
        find.descendant(of: dialog, matching: find.text('أحمد الحسني')).first);
    await tester.pumpAndSettle();
    expect(store.data[store.focusId!]!.givenName, 'أحمد');
  });
}
