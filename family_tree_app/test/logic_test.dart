import 'package:family_tree/data/sample_data.dart';
import 'package:family_tree/logic/gedcom.dart';
import 'package:family_tree/logic/kinship.dart';
import 'package:family_tree/logic/lineage.dart';
import 'package:family_tree/logic/relationship_names.dart';
import 'package:family_tree/logic/summary.dart';
import 'package:family_tree/logic/tree_layout.dart';
import 'package:family_tree/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FamilyData d;
  late KinshipCalculator k;
  final ar = ArabicRelationshipNamer();
  final en = EnglishRelationshipNamer();

  String id(String given, [String family = 'الحسني']) => d.persons.values
      .lastWhere((p) => p.givenName == given && p.familyName == family)
      .id;

  setUp(() {
    d = sampleFamily();
    k = KinshipCalculator(d);
  });

  group('relationship names', () {
    String nameAr(String a, String b) => ar.name(k.relation(a, b), d);
    String nameEn(String a, String b) => en.name(k.relation(a, b), d);

    test('direct line', () {
      expect(nameAr(id('أحمد'), id('محمد')), 'الأب');
      expect(nameAr(id('أحمد'), id('علي')), 'الجد من جهة الأب');
      expect(nameAr(id('أحمد'), id('فاطمة', 'العمري')), 'الجدة من جهة الأب');
      expect(nameAr(id('أحمد'), id('خديجة', 'الشامي')), 'الأم');
      expect(nameAr(id('علي'), id('نور')), 'ابنة الحفيد');
      expect(nameEn(id('أحمد'), id('حسن')), 'Great-grandfather (paternal)');
      expect(nameEn(id('حسن'), id('نور')), 'Great-great-granddaughter');
    });

    test('siblings, half siblings, uncles and cousins', () {
      expect(nameAr(id('أحمد'), id('مريم')), 'الأخت الشقيقة');
      expect(nameAr(id('محمد'), id('زيد')), 'الأخ لأب');
      expect(nameEn(id('محمد'), id('زيد')), 'Half-brother (paternal)');
      expect(nameAr(id('أحمد'), id('عمر')), 'العم');
      expect(nameAr(id('أحمد'), id('سارة')), 'العمة');
      expect(nameAr(id('أحمد'), id('هالة', 'الخطيب')), 'ابنة العمة');
      expect(nameAr(id('أحمد'), id('سالم')), 'ابن العم');
      expect(nameAr(id('هالة', 'الخطيب'), id('أحمد')), 'ابن الخال');
      expect(nameEn(id('أحمد'), id('سالم')), 'First cousin (paternal)');
      expect(
        nameEn(id('يوسف'), id('سالم')),
        'First cousin once removed (paternal)',
      );
      expect(nameAr(id('عمر'), id('يوسف')), 'حفيد الأخ');
    });

    test('marriage and in-laws', () {
      expect(nameAr(id('أحمد'), id('ليلى', 'النابلسي')), 'الزوجة');
      expect(nameAr(id('محمد'), id('ليلى', 'النابلسي')), 'زوجة الابن (الكنّة)');
      expect(nameAr(id('ليلى', 'النابلسي'), id('محمد')), 'والد الزوج (الحمو)');
      expect(nameAr(id('محمد'), id('عائشة', 'الحلبي')), 'زوجة الأب');
      expect(nameEn(id('أحمد'), id('يوسف', 'الخطيب')), "Aunt's husband");
    });
  });

  group('genetic relatedness', () {
    test('standard coefficients', () {
      expect(k.coefficientOfRelationship(id('أحمد'), id('محمد')), 0.5);
      expect(k.coefficientOfRelationship(id('أحمد'), id('مريم')), 0.5);
      expect(k.coefficientOfRelationship(id('محمد'), id('زيد')), 0.25);
      expect(k.coefficientOfRelationship(id('أحمد'), id('عمر')), 0.25);
      expect(k.coefficientOfRelationship(id('أحمد'), id('سالم')), 0.125);
      expect(
        k.coefficientOfRelationship(id('أحمد'), id('ليلى', 'النابلسي')),
        0,
      );
    });

    test('milk links do not count genetically', () {
      // Khaled is Sara's milk son but her nephew by blood (0.25).
      expect(k.coefficientOfRelationship(id('خالد'), id('سارة')), 0.25);
    });
  });

  group('mahram', () {
    MahramResult m(String a, String b) => k.mahram(a, b);

    test('blood', () {
      final r = m(id('أحمد'), id('سارة'));
      expect(r.status, MahramStatus.mahram);
      expect(r.reason, MahramReason.blood);
      expect(
        m(id('أحمد'), id('هالة', 'الخطيب')).status,
        MahramStatus.notMahram,
      );
      expect(m(id('أحمد'), id('نور')).reason, MahramReason.blood);
    });

    test('milk', () {
      // Hala (Sara's daughter) is Khaled's milk sister.
      final r = m(id('خالد'), id('هالة', 'الخطيب'));
      expect(r.status, MahramStatus.mahram);
      expect(r.reason, MahramReason.milk);
      // ...but not Ahmed's (Khaled's brother).
      expect(
        m(id('أحمد'), id('هالة', 'الخطيب')).status,
        MahramStatus.notMahram,
      );
    });

    test('marriage', () {
      expect(
        m(id('محمد'), id('ليلى', 'النابلسي')).reason,
        MahramReason.marriage,
      );
      expect(
        m(id('ليلى', 'النابلسي'), id('محمد')).reason,
        MahramReason.marriage,
      );
      final step = m(id('محمد'), id('عائشة', 'الحلبي'));
      expect(step.reason, MahramReason.marriage);
      expect(step.requiresConsummation, isFalse);
      expect(m(id('أحمد'), id('ليلى', 'النابلسي')).status, MahramStatus.spouse);
      expect(m(id('أحمد'), id('محمد')).status, MahramStatus.sameGender);
    });
  });

  test('demo family is recognised among the user\'s own people', () {
    final mine = const Person(id: 'mine', givenName: 'Me', gender: Gender.male);
    d.persons['mine'] = mine;
    final ids = sampleIdsIn(d);
    expect(ids.length, d.persons.length - 1);
    expect(ids.contains('mine'), isFalse);
  });

  test('family summary lists, seen from Ahmed', () {
    final sections = {
      for (final s in familySummary(d, id('أحمد')))
        s.group: s.ids.map((x) => d[x]!.givenName).toSet(),
    };
    expect(sections[SummaryGroup.parents], {'محمد', 'خديجة'});
    expect(sections[SummaryGroup.spouses], {'ليلى'});
    expect(sections[SummaryGroup.siblings], {'مريم', 'خالد'});
    expect(sections[SummaryGroup.children], {'يوسف', 'نور'});
    expect(sections[SummaryGroup.grandparents], {'علي', 'فاطمة'});
    // Father's siblings, including his half-brother Zaid.
    expect(sections[SummaryGroup.paternalUnclesAunts], {'سارة', 'عمر', 'زيد'});
    expect(sections[SummaryGroup.paternalCousins], {'هالة', 'سالم'});
    // Khadija's family isn't in the sample: no maternal groups.
    expect(sections.containsKey(SummaryGroup.maternalUnclesAunts), isFalse);
    // Siblings have no children yet.
    expect(sections.containsKey(SummaryGroup.nephewsNieces), isFalse);
  });

  test('family summary from Hala: her uncles are on her mother\'s side', () {
    final sections = {
      for (final s in familySummary(d, id('هالة', 'الخطيب')))
        s.group: s.ids.map((x) => d[x]!.givenName).toSet(),
    };
    expect(sections[SummaryGroup.maternalUnclesAunts], {'محمد', 'عمر', 'زيد'});
    expect(sections[SummaryGroup.maternalCousins], {
      'أحمد',
      'مريم',
      'خالد',
      'سالم',
    });
  });

  test('lineage', () {
    expect(
      lineage(d, id('نور'), sonWord: 'بن', daughterWord: 'بنت'),
      'نور بنت أحمد بن محمد بن علي بن حسن الحسني',
    );
    expect(
      lineage(
        d,
        id('أحمد'),
        sonWord: 'bin',
        daughterWord: 'bint',
        depth: 1,
        includeFamilyName: false,
      ),
      'أحمد bin محمد',
    );
  });

  test('family branches seen from the focus person', () {
    FamilyBranch b(String a, String c) => branchOf(k.relation(a, c), d);
    final ahmed = id('أحمد');
    expect(b(ahmed, ahmed), FamilyBranch.self);
    expect(b(ahmed, id('محمد')), FamilyBranch.ancestor);
    expect(b(ahmed, id('خديجة', 'الشامي')), FamilyBranch.ancestor);
    expect(b(ahmed, id('حسن')), FamilyBranch.ancestor);
    expect(b(ahmed, id('نور')), FamilyBranch.descendant);
    expect(b(ahmed, id('مريم')), FamilyBranch.sibling);
    expect(b(ahmed, id('عمر')), FamilyBranch.paternal); // paternal uncle
    expect(b(ahmed, id('سالم')), FamilyBranch.paternal); // his son
    expect(b(ahmed, id('هالة', 'الخطيب')), FamilyBranch.paternal);
    expect(b(ahmed, id('ليلى', 'النابلسي')), FamilyBranch.other); // wife
    // From Hala's side, Ahmed is on her mother's side.
    expect(b(id('هالة', 'الخطيب'), ahmed), FamilyBranch.maternal);
  });

  test('married-in spouses are told apart from the family line', () {
    for (final (name, family) in [
      ('فاطمة', 'العمري'),
      ('عائشة', 'الحلبي'),
      ('خديجة', 'الشامي'),
      ('ليلى', 'النابلسي'),
      ('يوسف', 'الخطيب'),
      ('نورة', 'القحطاني'),
    ]) {
      expect(isMarriedIn(d, id(name, family)), isTrue, reason: name);
    }
    for (final name in ['حسن', 'علي', 'محمد', 'سارة', 'أحمد', 'نور']) {
      expect(isMarriedIn(d, id(name)), isFalse, reason: name);
    }
    expect(isMarriedIn(d, id('هالة', 'الخطيب')), isFalse);

    // A top couple with no parents: the husband is the family line.
    final top = FamilyData(
      persons: {
        'h': const Person(id: 'h', givenName: 'H', gender: Gender.male),
        'w': const Person(id: 'w', givenName: 'W', gender: Gender.female),
      },
      unions: [const Union(id: 'u', partnerA: 'h', partnerB: 'w')],
    );
    expect(isMarriedIn(top, 'h'), isFalse);
    expect(isMarriedIn(top, 'w'), isTrue);
  });

  test('GEDCOM round trip keeps people, marriages and links', () {
    final text = Gedcom.export(d);
    expect(text, contains('0 HEAD'));
    expect(text, contains('2 PEDI foster'));
    final back = Gedcom.import(text);
    expect(back.persons.length, d.persons.length);
    expect(back.unions.length, d.unions.length);
    expect(back.links.length, d.links.length);
    expect(back.links.where((l) => l.kind == ParentKind.milk).length, 2);
    final noor = back.persons.values.firstWhere((p) => p.givenName == 'نور');
    expect(noor.birthDate, DateTime(2015, 3, 14));
    expect(noor.residences.first.lat, closeTo(25.2048, 1e-6));
    final k2 = KinshipCalculator(back);
    final ahmed = back.persons.values.lastWhere((p) => p.givenName == 'أحمد');
    final salem = back.persons.values.firstWhere((p) => p.givenName == 'سالم');
    expect(ar.name(k2.relation(ahmed.id, salem.id), back), 'ابن العم');
  });

  test('GEDCOM import of a foreign file', () {
    const ged = '''
0 HEAD
1 CHAR UTF-8
0 @I1@ INDI
1 NAME John /Smith/
1 SEX M
1 BIRT
2 DATE ABT 1950
0 @I2@ INDI
1 NAME Mary /Jones/
1 SEX F
0 @I3@ INDI
1 NAME Ann /Smith/
1 SEX F
1 BIRT
2 DATE 3 FEB 1980
2 PLAC London
0 @F1@ FAM
1 HUSB @I1@
1 WIFE @I2@
1 MARR
2 DATE JUN 1975
1 CHIL @I3@
0 TRLR
''';
    final g = Gedcom.import(ged);
    expect(g.persons.length, 3);
    final ann = g.persons.values.firstWhere((p) => p.givenName == 'Ann');
    expect(ann.familyName, 'Smith');
    expect(ann.birthPlace, 'London');
    expect(ann.birthDate, DateTime(1980, 2, 3));
    expect(g.parentsOf(ann.id).length, 2);
    expect(g.unions.single.startDate, DateTime(1975, 6, 1));
  });

  group('layout', () {
    test('no overlapping cards and generations stacked', () {
      for (final focus in d.persons.keys) {
        final layout = TreeLayoutEngine(
          d,
          scope: const TreeScope(showUnclesAunts: true),
        ).layout(focus);
        expect(layout.positions.containsKey(focus), isTrue);
        final rects = layout.positions.keys.map(layout.rectOf).toList();
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(
              rects[i].overlaps(rects[j]),
              isFalse,
              reason: 'cards overlap with focus ${d[focus]!.givenName}',
            );
          }
        }
        for (final e in layout.familyEdges) {
          for (final p in e.parents) {
            expect(
              layout.positions[p]!.dy < layout.positions[e.child]!.dy,
              isTrue,
            );
          }
        }
      }
    });

    test('focus shows parents, siblings, spouse and children', () {
      final layout = TreeLayoutEngine(d).layout(id('أحمد'));
      for (final who in [
        id('محمد'),
        id('خديجة', 'الشامي'),
        id('مريم'),
        id('خالد'),
        id('ليلى', 'النابلسي'),
        id('نور'),
        id('حسن'),
      ]) {
        expect(layout.positions.containsKey(who), isTrue);
      }
      expect(layout.generation[id('نور')], 1);
      expect(layout.generation[id('علي')], -2);
    });

    test('siblings and uncles/aunts can be folded into list cards', () {
      final folded = TreeLayoutEngine(
        d,
        fold: foldableGroups,
      ).layout(id('أحمد'));
      final sibs =
          folded.groups[groupNodeId(id('أحمد'), SummaryGroup.siblings)]!;
      final paternal = folded
          .groups[groupNodeId(id('أحمد'), SummaryGroup.paternalUnclesAunts)]!;
      expect(sibs.members, [id('مريم'), id('خالد')]);
      expect(paternal.members.map((m) => d[m]!.givenName), [
        'سارة',
        'عمر',
        'زيد',
      ]);
      // Folded people are not cards; the list card sits in their row.
      expect(folded.positions.containsKey(id('عمر')), isFalse);
      expect(folded.positions.containsKey(id('مريم')), isFalse);
      expect(
        folded.generation[groupNodeId(id('أحمد'), SummaryGroup.siblings)],
        0,
      );
      expect(
        folded.generation[groupNodeId(
          id('أحمد'),
          SummaryGroup.paternalUnclesAunts,
        )],
        -1,
      );
      // Connected to their parents like people.
      expect(
        folded.familyEdges.any(
          (e) =>
              e.child ==
                  groupNodeId(id('أحمد'), SummaryGroup.paternalUnclesAunts) &&
              e.parents.contains(id('علي')),
        ),
        isTrue,
      );
      // Uncles on the father's side, beside him (not past the mother).
      final father = folded.rectOf(id('محمد'));
      final mother = folded.rectOf(id('خديجة', 'الشامي'));
      final pg = folded.rectOf(
        groupNodeId(id('أحمد'), SummaryGroup.paternalUnclesAunts),
      );
      expect(
        (pg.center.dx - father.center.dx).abs(),
        lessThan((pg.center.dx - mother.center.dx).abs()),
      );
      // No overlaps, and narrower than the unfolded tree.
      final rects = folded.positions.keys.map(folded.rectOf).toList();
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse);
        }
      }
      final full = TreeLayoutEngine(d).layout(id('أحمد'));
      expect(folded.size.width, lessThan(full.size.width));

      // Opening one group shows its cards in a box (a grid, not a wide
      // row); the others stay lists.
      final paternalId =
          groupNodeId(id('أحمد'), SummaryGroup.paternalUnclesAunts);
      final open = TreeLayoutEngine(
        d,
        fold: foldableGroups,
        boxColumns: 2,
        expanded: {groupKey(id('أحمد'), SummaryGroup.paternalUnclesAunts)},
      ).layout(id('أحمد'));
      final box = open.groups[paternalId]!;
      expect(box.boxed, isTrue);
      expect((box.columns, box.rows), (2, 2));
      final r = open.rectOf(paternalId);
      expect(r.width, lessThan(open.cardSize.width * 3));
      expect(r.height, greaterThan(open.cardSize.height * 2));
      // Taller rows push the next ones down: nothing overlaps.
      final all = open.positions.keys.map(open.rectOf).toList();
      for (var i = 0; i < all.length; i++) {
        for (var j = i + 1; j < all.length; j++) {
          expect(all[i].overlaps(all[j]), isFalse);
        }
      }
      expect(open.positions.containsKey(id('عمر')), isFalse);
      expect(
        open.groups.containsKey(groupNodeId(id('أحمد'), SummaryGroup.siblings)),
        isTrue,
      );
    });

    test('couples and different families get a wider gap than siblings', () {
      final layout = TreeLayoutEngine(
        d,
        unitGap: 40,
        familyGap: 110,
        spouseGap: 44,
      ).layout(id('أحمد'));
      double gap(String a, String b) {
        final ra = layout.rectOf(a), rb = layout.rectOf(b);
        return ra.left < rb.left ? rb.left - ra.right : ra.left - rb.right;
      }

      // Siblings Khaled and Maryam (both single): sibling gap.
      expect(gap(id('خالد'), id('مريم')), closeTo(40, 0.5));
      // Maryam next to the couple Ahmed + Laila: family gap.
      final m = layout.rectOf(id('مريم'));
      final couple = [
        id('أحمد'),
        id('ليلى', 'النابلسي'),
      ].map(layout.rectOf).reduce((a, b) => a.expandToInclude(b));
      final g = m.left < couple.left
          ? couple.left - m.right
          : m.left - couple.right;
      expect(g, greaterThanOrEqualTo(110 - 0.5));
    });

    test('only groups too large for the screen are folded', () {
      final ali = id('علي'), ahmed = id('أحمد');
      // Ali's 4 children + 3 spouses = 7 cards; more than 3 fit → folded.
      final small = TreeLayoutEngine(d, fold: foldableGroups, foldAbove: 3)
          .layout(ali);
      final kids = small.groups[groupNodeId(ali, SummaryGroup.children)]!;
      expect(kids.members.map((m) => d[m]!.givenName),
          ['محمد', 'سارة', 'عمر', 'زيد']);
      expect(small.generation[groupNodeId(ali, SummaryGroup.children)], 1);
      // Grandchildren hang from the folded children: not shown.
      expect(small.positions.containsKey(ahmed), isFalse);
      expect(
          small.familyEdges.any((e) =>
              e.child == groupNodeId(ali, SummaryGroup.children) &&
              e.parents.contains(ali)),
          isTrue);
      // A wide screen fits them all: nothing folded.
      final wide = TreeLayoutEngine(d, fold: foldableGroups, foldAbove: 10)
          .layout(ali);
      expect(wide.groups, isEmpty);
      expect(wide.positions.containsKey(ahmed), isTrue);
      // From Ahmed on a phone: only the uncles (5 cards) are folded.
      final phone = TreeLayoutEngine(d, fold: foldableGroups, foldAbove: 3)
          .layout(ahmed);
      expect(phone.groups.values.map((g) => g.group),
          [SummaryGroup.paternalUnclesAunts]);
      // Opening Ali's children shows their cards in a box of 3 columns.
      final open = TreeLayoutEngine(d,
              fold: foldableGroups,
              foldAbove: 3,
              expanded: {groupKey(ali, SummaryGroup.children)})
          .layout(ali);
      final box = open.groups[groupNodeId(ali, SummaryGroup.children)]!;
      expect((box.boxed, box.columns, box.rows), (true, 3, 2));
      expect(boxCardOffset(box, 4, open.cardSize).dy,
          greaterThan(boxCardOffset(box, 0, open.cardSize).dy));
    });

    test('the families of extra focus people are folded too', () {
      // Layla (Ahmed's wife) as a second focus, with her parents and
      // six brothers and sisters.
      final data = sampleFamily();
      final ahmed = data.persons.values
          .lastWhere((p) => p.givenName == 'أحمد')
          .id;
      final layla = data.persons.values
          .firstWhere((p) => p.givenName == 'ليلى')
          .id;
      void person(String id, int year) => data.persons[id] = Person(
        id: id,
        givenName: id,
        birthDate: DateTime(year),
      );
      void child(String c, String p) =>
          data.links.add(ParentLink(id: '$c-$p', parentId: p, childId: c));
      person('lf', 1950);
      person('lm', 1955);
      for (final p in ['lf', 'lm']) {
        child(layla, p);
      }
      for (var i = 0; i < 6; i++) {
        person('s$i', 1980 + i);
        child('s$i', 'lf');
        child('s$i', 'lm');
      }
      final full = TreeLayoutEngine(data).layout(ahmed, extraFocus: {layla});
      final folded = TreeLayoutEngine(
        data,
        fold: foldableGroups,
      ).layout(ahmed, extraFocus: {layla});
      final hers = folded.groups[groupNodeId(layla, SummaryGroup.siblings)]!;
      expect(hers.members.length, 6);
      expect(folded.positions.containsKey('s0'), isFalse);
      // Connected to her parents, on her row.
      expect(folded.generation[groupNodeId(layla, SummaryGroup.siblings)], 0);
      expect(
        folded.familyEdges.any(
          (e) =>
              e.child == groupNodeId(layla, SummaryGroup.siblings) &&
              e.parents.contains('lf'),
        ),
        isTrue,
      );
      // Opening her siblings boxes only them.
      final open = TreeLayoutEngine(
        data,
        fold: foldableGroups,
        expanded: {groupKey(layla, SummaryGroup.siblings)},
      ).layout(ahmed, extraFocus: {layla});
      expect(
          open.groups[groupNodeId(layla, SummaryGroup.siblings)]!.boxed, isTrue);
      expect(
        open.groups.containsKey(groupNodeId(ahmed, SummaryGroup.siblings)),
        isTrue,
      );
      // Everyone is still there, as a card or in exactly one list.
      final listed = [for (final g in folded.groups.values) ...g.members];
      expect(listed.toSet().length, listed.length);
      // (Spouses of folded people are not drawn.)
      final got = {...folded.personIds, ...listed};
      final want = full.personIds
          .where((x) => !data.spousesOf(x).any(listed.contains))
          .toSet();
      expect(got, want);
      final rects = folded.positions.keys.map(folded.rectOf).toList();
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse);
        }
      }
      expect(folded.size.width, lessThan(full.size.width - 4 * 150));
    });

    test('several focus people: combined tree with aligned generations', () {
      final ahmed = id('أحمد'), salem = id('سالم'), hala = id('هالة', 'الخطيب');
      final layout = TreeLayoutEngine(d)
          .layout(ahmed, extraFocus: {salem, hala});
      final g = layout.generation;
      // Each focus person and their own family are in the tree.
      for (final who in [
        ahmed, salem, hala,
        id('عمر'), id('نورة', 'القحطاني'), // Salem's parents
        id('سارة'), id('يوسف', 'الخطيب'), // Hala's parents
        id('محمد'), id('علي'),
      ]) {
        expect(layout.positions.containsKey(who), isTrue);
      }
      // Cousins share the main focus's row; uncles are one row up.
      expect(g[salem], 0);
      expect(g[hala], 0);
      expect(g[id('عمر')], -1);
      expect(g[id('علي')], -2);
      // No overlaps, and every parent sits above their child.
      final rects = layout.positions.keys.map(layout.rectOf).toList();
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse);
        }
      }
      for (final e in layout.familyEdges) {
        for (final p in e.parents) {
          expect(
            layout.positions[p]!.dy,
            lessThan(layout.positions[e.child]!.dy),
          );
        }
      }
      // A single focus shows fewer people than the combined tree.
      final single = TreeLayoutEngine(d).layout(ahmed);
      expect(single.positions.containsKey(salem), isFalse);
      expect(layout.positions.length, greaterThan(single.positions.length));
    });

    test('an extra focus with no connection still appears', () {
      final data = sampleFamily();
      data.persons['x'] = const Person(id: 'x', givenName: 'X');
      final ahmed = data.persons.values.lastWhere((p) => p.givenName == 'أحمد');
      final layout = TreeLayoutEngine(data).layout(ahmed.id, extraFocus: {'x'});
      expect(layout.positions.containsKey('x'), isTrue);
      expect(layout.generation['x'], 0);
    });

    test('RTL mirrors horizontally', () {
      final ltr = TreeLayoutEngine(d).layout(id('أحمد'));
      final rtl = TreeLayoutEngine(d).layout(id('أحمد'), rtl: true);
      final a = id('محمد');
      expect(
        rtl.positions[a]!.dx,
        closeTo(
          ltr.size.width - ltr.positions[a]!.dx - ltr.cardSize.width,
          1e-6,
        ),
      );
    });
  });
}
