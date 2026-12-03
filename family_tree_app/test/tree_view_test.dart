import 'package:family_tree/data/repository.dart';
import 'package:family_tree/data/sample_data.dart';
import 'package:family_tree/main.dart';
import 'package:family_tree/state/account.dart';
import 'package:family_tree/state/settings_store.dart';
import 'package:family_tree/state/tree_store.dart';
import 'package:family_tree/ui/widgets/tree_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phone-sized app with the sample family, focused on Ahmed.
Future<TreeStore> pumpPhone(WidgetTester tester) async {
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
  tester.view.physicalSize = const Size(390, 844);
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
}
