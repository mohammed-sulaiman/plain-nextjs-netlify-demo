import 'dart:math' as math;
import 'dart:ui';

import '../models/models.dart';
import 'summary.dart';

/// What part of the family to show around the focus person.
class TreeScope {
  final int ancestorDepth;
  final int descendantDepth;
  final bool showSiblings;
  final bool showUnclesAunts;
  final bool showSpouses;

  const TreeScope({
    this.ancestorDepth = 3,
    this.descendantDepth = 3,
    this.showSiblings = true,
    this.showUnclesAunts = true,
    this.showSpouses = true,
  });

  TreeScope copyWith({
    int? ancestorDepth,
    int? descendantDepth,
    bool? showSiblings,
    bool? showUnclesAunts,
    bool? showSpouses,
  }) => TreeScope(
    ancestorDepth: ancestorDepth ?? this.ancestorDepth,
    descendantDepth: descendantDepth ?? this.descendantDepth,
    showSiblings: showSiblings ?? this.showSiblings,
    showUnclesAunts: showUnclesAunts ?? this.showUnclesAunts,
    showSpouses: showSpouses ?? this.showSpouses,
  );

  Map<String, dynamic> toJson() => {
    'ancestorDepth': ancestorDepth,
    'descendantDepth': descendantDepth,
    'showSiblings': showSiblings,
    'showUnclesAunts': showUnclesAunts,
    'showSpouses': showSpouses,
  };

  factory TreeScope.fromJson(Map<String, dynamic> j) => TreeScope(
    ancestorDepth: j['ancestorDepth'] as int? ?? 3,
    descendantDepth: j['descendantDepth'] as int? ?? 3,
    showSiblings: j['showSiblings'] as bool? ?? true,
    showUnclesAunts: j['showUnclesAunts'] as bool? ?? true,
    showSpouses: j['showSpouses'] as bool? ?? true,
  );
}

class SpouseEdge {
  final String a;
  final String b;
  final UnionStatus status;
  const SpouseEdge(this.a, this.b, this.status);
}

/// Connects one child to its visible parents (one or two).
class FamilyEdge {
  final List<String> parents;
  final String child;
  final ParentKind kind;
  const FamilyEdge(this.parents, this.child, this.kind);
}

/// Groups of the focus person's family that can be folded into one list
/// card in the tree instead of a wide row of cards.
const foldableGroups = {
  SummaryGroup.siblings,
  SummaryGroup.paternalUnclesAunts,
  SummaryGroup.maternalUnclesAunts,
  SummaryGroup.children,
};

/// Row of a folded group relative to its owner.
int _groupRow(SummaryGroup g) => switch (g) {
  SummaryGroup.paternalUnclesAunts || SummaryGroup.maternalUnclesAunts => -1,
  SummaryGroup.children => 1,
  _ => 0,
};

/// Identifies [group] of the family around focus person [owner] (used to
/// remember which groups were opened).
String groupKey(String owner, SummaryGroup group) => '$owner|${group.name}';

/// Id of the list card standing for a folded group in [TreeLayout].
String groupNodeId(String owner, SummaryGroup group) =>
    'group:${groupKey(owner, group)}';

/// A folded group: drawn as one list card where its people would be.
class LayoutGroup {
  /// The person whose siblings / uncles and aunts / children these are
  /// (a focus person, or for children any parent shown in the tree).
  final String owner;
  final SummaryGroup group;
  final List<String> members; // sorted by birth
  final List<String> parents; // their parents, as connected in the tree
  /// Opened: drawn as a box with everyone's full card in a grid, instead
  /// of a short list of names.
  final bool boxed;

  /// Columns of the grid when [boxed].
  final int columns;

  const LayoutGroup(
    this.owner,
    this.group,
    this.members,
    this.parents, {
    this.boxed = false,
    this.columns = 1,
  });

  /// Rows of the grid when [boxed].
  int get rows => (members.length / columns).ceil();

  String get key => groupKey(owner, group);
}

/// Inner layout of an opened group's box (shared with the widget that
/// draws it): a header, then the cards in a grid.
const double boxHeader = 44;
const double boxPad = 8;
const double boxGap = 10;

/// Size of the box of an opened group with cards of [card].
Size boxSize(LayoutGroup g, Size card) => Size(
  g.columns * card.width + (g.columns - 1) * boxGap + boxPad * 2,
  boxHeader + g.rows * card.height + (g.rows - 1) * boxGap + boxPad,
);

/// Top-left of member [i]'s card inside its group's box.
Offset boxCardOffset(LayoutGroup g, int i, Size card, {bool rtl = false}) {
  var col = i % g.columns;
  if (rtl) col = g.columns - 1 - col;
  final row = i ~/ g.columns;
  return Offset(
    boxPad + col * (card.width + boxGap),
    boxHeader + row * (card.height + boxGap),
  );
}

class TreeLayout {
  final Map<String, Offset> positions; // top-left of each card
  final Map<String, int> generation; // relative to focus
  final Size size;
  final Size cardSize;
  final List<SpouseEdge> spouseEdges;
  final List<FamilyEdge> familyEdges;

  /// Folded groups by node id (see [groupNodeId]); their nodes are in
  /// [positions] like people.
  final Map<String, LayoutGroup> groups;

  const TreeLayout({
    required this.positions,
    required this.generation,
    required this.size,
    required this.cardSize,
    required this.spouseEdges,
    required this.familyEdges,
    this.groups = const {},
    this.sizes = const {},
  });

  /// Positions of people only (without folded group cards).
  Iterable<String> get personIds =>
      positions.keys.where((id) => !groups.containsKey(id));

  /// Sizes of nodes that are not one card (boxes of opened groups).
  final Map<String, Size> sizes;

  Rect rectOf(String id) => positions[id]! & (sizes[id] ?? cardSize);
}

class _Unit {
  final List<String> members; // left → right
  double desired = double.infinity;
  double x = 0; // left
  _Unit(this.members);
}

/// Generational "hourglass" layout centred on a focus person: ancestors
/// above, descendants below, siblings and spouses on the focus row.
class TreeLayoutEngine {
  final FamilyData data;
  final TreeScope scope;
  final Size cardSize;

  /// Gap between siblings (single people with the same parents).
  final double unitGap;

  /// Gap next to a couple, and between people from different families, so
  /// each small family reads as a group within its row.
  final double familyGap;
  final double spouseGap;
  final double rowGap;
  final double margin;

  /// Groups around each focus person shown as one list card each.
  final Set<SummaryGroup> fold;

  /// Groups (see [groupKey]) opened as cards although their kind is folded.
  final Set<String> expanded;

  /// Columns of the grid of an opened group's box.
  final int boxColumns;

  /// A group is folded only when it would take more than this many cards
  /// (its people and their spouses), i.e. more than fit on the screen.
  final int foldAbove;

  TreeLayoutEngine(
    this.data, {
    this.scope = const TreeScope(),
    this.fold = const {},
    this.expanded = const {},
    this.foldAbove = 0,
    this.boxColumns = 3,
    this.cardSize = const Size(150, 120),
    this.unitGap = 48,
    this.familyGap = 48,
    this.spouseGap = 24,
    this.rowGap = 90,
    this.margin = 60,
  });

  /// People shown around one focus person, with generations relative to
  /// them (0 = their row, negative = above). [spouseOnly] collects people
  /// shown only as someone's spouse.
  Map<String, int> _around(
    String focusId,
    Set<String> spouseOnly, [
    Map<String, LayoutGroup>? folded,
  ]) {
    final gen = <String, int>{focusId: 0};

    /// Adds [members] (the [g] of [owner]) to row [row], or folds them into
    /// one list card when there are too many. Returns those added as cards.
    List<String> addGroup(
      String owner,
      SummaryGroup g,
      Iterable<String> members,
      List<String> parents,
      int row,
    ) {
      final list = members
          .where((m) => m != focusId && !gen.containsKey(m))
          .toSet()
          .toList();
      if (list.isEmpty) return const [];
      var cards = list.length;
      if (scope.showSpouses) {
        for (final m in list) {
          cards += data.spousesOf(m).length;
        }
      }
      final fold = folded != null && this.fold.contains(g) && cards > foldAbove;
      if (fold) {
        // Opened groups become a box of cards rather than a wide row.
        final key = groupKey(owner, g);
        folded.putIfAbsent(
          key,
          () => LayoutGroup(
            owner,
            g,
            list,
            parents,
            boxed: expanded.contains(key),
          ),
        );
        return const [];
      }
      for (final m in list) {
        gen[m] = row;
      }
      return list;
    }

    // Ancestors.
    var frontier = [focusId];
    for (var d = 1; d <= scope.ancestorDepth; d++) {
      final next = <String>[];
      for (final x in frontier) {
        final kinds = x == focusId ? null : {ParentKind.biological};
        for (final p in data.parentsOf(x, kinds: kinds)) {
          if (gen.containsKey(p)) continue;
          gen[p] = -d;
          next.add(p);
        }
      }
      frontier = next;
    }

    // Siblings and uncles/aunts.
    if (scope.showSiblings) {
      final parents = data.parentsOf(focusId);
      addGroup(
        focusId,
        SummaryGroup.siblings,
        [for (final p in parents) ...data.childrenOf(p)],
        parents,
        0,
      );
    }
    if (scope.showUnclesAunts && scope.ancestorDepth >= 2) {
      final father = data.fatherOf(focusId);
      final mother = data.motherOf(focusId);
      for (final p in data.parentsOf(focusId, kinds: {ParentKind.biological})) {
        final g = p == father
            ? SummaryGroup.paternalUnclesAunts
            : p == mother
            ? SummaryGroup.maternalUnclesAunts
            : null;
        final sibs = data.siblingsOf(p);
        if (g == null) {
          for (final s in sibs) {
            gen.putIfAbsent(s, () => -1);
          }
        } else {
          addGroup(
            focusId,
            g,
            sibs,
            data.parentsOf(p, kinds: {ParentKind.biological}),
            -1,
          );
        }
      }
    }

    // Descendants.
    frontier = [focusId];
    for (var d = 1; d <= scope.descendantDepth; d++) {
      final next = <String>[];
      for (final x in frontier) {
        final kids = data.childrenOf(x).where((c) => !gen.containsKey(c));
        if (kids.isEmpty) continue;
        // The list card hangs from the parents all these children share.
        final common = kids
            .map((c) => data.parentsOf(c).toSet())
            .reduce((a, b) => a.intersection(b));
        next.addAll(
          addGroup(x, SummaryGroup.children, kids, [
            x,
            ...common.where((p) => p != x),
          ], d),
        );
      }
      frontier = next;
    }

    // Spouses on the same row.
    if (scope.showSpouses) {
      for (final id in gen.keys.toList()) {
        for (final s in data.spousesOf(id)) {
          if (!gen.containsKey(s)) {
            gen[s] = gen[id]!;
            spouseOnly.add(s);
          }
        }
      }
    }
    return gen;
  }

  /// Generation of everyone connected to [root] (parents −1, children +1,
  /// spouses 0), used to line up the trees of several focus people.
  Map<String, int> _generationsFrom(String root) {
    final gen = <String, int>{root: 0};
    final queue = [root];
    while (queue.isNotEmpty) {
      final x = queue.removeAt(0);
      final g = gen[x]!;
      void visit(String y, int gy) {
        if (gen.containsKey(y)) return;
        gen[y] = gy;
        queue.add(y);
      }

      for (final p in data.parentsOf(x)) {
        visit(p, g - 1);
      }
      for (final c in data.childrenOf(x)) {
        visit(c, g + 1);
      }
      for (final s in data.spousesOf(x)) {
        visit(s, g);
      }
    }
    return gen;
  }

  /// Folded groups in a row: siblings beside their brother or sister,
  /// uncles and aunts beside the parent they belong to (on the outer side:
  /// father's side left, mother's right).
  void _placeGroups(
    List<_Unit> units,
    Map<String, LayoutGroup> groups,
    bool Function(LayoutGroup, _Unit) before,
  ) {
    for (final u in units) {
      final grp = groups[u.members.first];
      if (grp == null || u.desired.isFinite) continue;
      final anchor = switch (grp.group) {
        SummaryGroup.paternalUnclesAunts => data.fatherOf(grp.owner),
        SummaryGroup.maternalUnclesAunts => data.motherOf(grp.owner),
        _ => grp.owner,
      };
      final au = units.where((o) => o.members.contains(anchor));
      if (au.isEmpty || !au.first.desired.isFinite) continue;
      final left = switch (grp.group) {
        SummaryGroup.paternalUnclesAunts => true,
        SummaryGroup.maternalUnclesAunts => false,
        _ => before(grp, au.first),
      };
      u.desired = au.first.desired + (left ? -0.5 : 0.5);
    }
  }

  /// Lays out the family around [focusId]; with [extraFocus], the combined
  /// tree around all of them (generations aligned to [focusId]).
  TreeLayout layout(
    String focusId, {
    bool rtl = false,
    Set<String> extraFocus = const {},
  }) {
    final spouseOnly = <String>{};
    if (data[focusId] == null) {
      return TreeLayout(
        positions: const {},
        generation: const {},
        size: Size.zero,
        cardSize: cardSize,
        spouseEdges: const [],
        familyEdges: const [],
      );
    }
    final folded = <String, LayoutGroup>{};
    final gen = _around(focusId, spouseOnly, folded);
    final extras = extraFocus
        .where((f) => f != focusId && data[f] != null)
        .toList();
    if (extras.isNotEmpty) {
      final global = _generationsFrom(focusId);
      for (final f in extras) {
        final local = <String>{};
        final around = _around(f, local, folded);
        // Not connected to the main focus: keep its own rows.
        final offset = global[f] ?? 0;
        for (final e in around.entries) {
          if (gen.containsKey(e.key)) continue;
          gen[e.key] = global[e.key] ?? (e.value + offset);
          if (local.contains(e.key)) spouseOnly.add(e.key);
        }
      }
    }
    final multi = extras.isNotEmpty;

    // Folded groups: people shown anyway (e.g. around another focus) stay
    // cards; the rest become one list card in their row.
    final groups = <String, LayoutGroup>{};
    final inGroup = <String>{};
    for (final f in folded.values) {
      final owner = f.owner, g = f.group;
      if (!gen.containsKey(owner)) continue;
      final members =
          f.members
              .where((m) => !gen.containsKey(m) && !inGroup.contains(m))
              .toSet()
              .toList()
            ..sort(data.compareByBirth);
      if (members.isEmpty) continue;
      inGroup.addAll(members);
      final id = groupNodeId(owner, g);
      groups[id] = LayoutGroup(
        owner,
        g,
        members,
        f.parents,
        boxed: f.boxed,
        columns: f.boxed ? math.min(boxColumns, members.length) : 1,
      );
      gen[id] = gen[owner]! + _groupRow(g);
    }
    // Siblings sit on the outer side of their brother or sister's couple.
    bool before(LayoutGroup g, _Unit ownerUnit) =>
        ownerUnit.members.length > 1 && ownerUnit.members.first == g.owner;

    // Build rows of units (a person with their visible spouses).
    final rows = <int, List<_Unit>>{};
    final assigned = <String>{};
    final rowMembers = <int, List<String>>{};
    for (final e in gen.entries) {
      if (groups.containsKey(e.key)) continue;
      rowMembers.putIfAbsent(e.value, () => []).add(e.key);
    }
    for (final entry in rowMembers.entries) {
      final ids = entry.value..sort(data.compareByBirth);
      // Blood-line members first so they become the core of their unit.
      ids.sort(
        (a, b) => (spouseOnly.contains(a) ? 1 : 0).compareTo(
          spouseOnly.contains(b) ? 1 : 0,
        ),
      );
      final units = <_Unit>[];
      for (final id in ids) {
        if (assigned.contains(id)) continue;
        assigned.add(id);
        final spouses = data
            .spousesOf(id)
            .where((s) => gen[s] == entry.key && !assigned.contains(s))
            .toList();
        assigned.addAll(spouses);
        final members = <String>[];
        if (spouses.isEmpty) {
          members.add(id);
        } else {
          // husband in the middle of several wives, or simple couple.
          final first = spouses.first;
          final rest = spouses.skip(1);
          final idMale = data[id]!.gender == Gender.male;
          if (spouses.length == 1) {
            members.addAll(idMale ? [id, first] : [first, id]);
          } else {
            members
              ..add(first)
              ..add(id)
              ..addAll(rest);
          }
        }
        units.add(_Unit(members));
      }
      rows[entry.key] = units;
    }
    final groupUnits = <String, _Unit>{
      for (final id in groups.keys) id: _Unit([id]),
    };
    bool isGroup(_Unit u) => groups.containsKey(u.members.first);
    for (final e in groupUnits.entries) {
      if (gen[e.key] != 0) rows.putIfAbsent(gen[e.key]!, () => []).add(e.value);
    }

    final positionsX = <String, double>{};
    final sizes = <String, Size>{
      for (final e in groups.entries)
        if (e.value.boxed) e.key: boxSize(e.value, cardSize),
    };
    Size sizeOf(String id) => sizes[id] ?? cardSize;
    double unitWidth(_Unit u) =>
        u.members.map((m) => sizeOf(m).width).reduce((a, b) => a + b) +
        (u.members.length - 1) * spouseGap;
    double centerOf(String id) => positionsX[id]! + sizeOf(id).width / 2;
    void setX(_Unit u) {
      var x = u.x;
      for (final m in u.members) {
        positionsX[m] = x;
        x += sizeOf(m).width + spouseGap;
      }
    }

    // Gap between two neighbouring units of a row.
    Set<String> parentsOfUnit(_Unit u) => {
      for (final m in u.members)
        if (groups[m] != null)
          ...groups[m]!.parents
        else if (!spouseOnly.contains(m))
          ...data.parentsOf(m),
    };
    double gapBetween(_Unit? a, _Unit b) {
      if (a == null) return 0;
      if (a.members.length > 1 || b.members.length > 1) return familyGap;
      final pa = parentsOfUnit(a), pb = parentsOfUnit(b);
      final siblings = pa.isNotEmpty && pa.intersection(pb).isNotEmpty;
      return siblings ? unitGap : familyGap;
    }

    void place(List<_Unit> units) {
      units.sort((a, b) => a.desired.compareTo(b.desired));
      var cursor = -double.infinity;
      _Unit? prev;
      for (final u in units) {
        final w = unitWidth(u);
        if (prev != null) cursor += gapBetween(prev, u);
        final want = u.desired.isFinite
            ? u.desired - w / 2
            : (cursor.isFinite ? cursor : 0);
        u.x = math.max(cursor, want).toDouble();
        cursor = u.x + w;
        prev = u;
      }
      // Shift the row so that, on average, units sit where they want to be.
      final finite = units.where((u) => u.desired.isFinite).toList();
      if (finite.isNotEmpty) {
        final avg =
            finite
                .map((u) => u.desired - (u.x + unitWidth(u) / 2))
                .reduce((a, b) => a + b) /
            finite.length;
        for (final u in units) {
          u.x += avg;
        }
      }
      units.forEach(setX);
    }

    // Focus row: birth order. With several focus people, people from the
    // same branch sit together: sort by their line of ancestors first.
    final row0 = rows[0] ?? [];
    if (multi) {
      String lineKey(_Unit u) {
        final core = u.members.firstWhere(
          (m) => !spouseOnly.contains(m),
          orElse: () => u.members.first,
        );
        final line = <String>[];
        var x = core;
        for (var i = 0; i < 12; i++) {
          final parents = data.parentsOf(x, kinds: {ParentKind.biological});
          if (parents.isEmpty) break;
          x = data.fatherOf(x) ?? parents.first;
          line.insert(0, x);
        }
        return line.join('/');
      }

      final keys = {for (final u in row0) u: lineKey(u)};
      row0.sort((a, b) {
        final c = keys[a]!.compareTo(keys[b]!);
        return c != 0
            ? c
            : data.compareByBirth(a.members.first, b.members.first);
      });
    }
    for (final e in groupUnits.entries) {
      final grp = groups[e.key]!;
      if (gen[e.key] != 0) continue;
      final i = grp.group == SummaryGroup.siblings
          ? row0.indexWhere((u) => u.members.contains(grp.owner))
          : -1;
      if (i < 0) {
        row0.add(e.value);
      } else {
        row0.insert(before(grp, row0[i]) ? i : i + 1, e.value);
      }
    }
    var cursor0 = 0.0;
    _Unit? prev0;
    for (final u in row0) {
      cursor0 += gapBetween(prev0, u);
      prev0 = u;
      u.x = cursor0;
      setX(u);
      cursor0 += unitWidth(u);
      u.desired = u.x + unitWidth(u) / 2;
    }

    final gens = rows.keys.toList()..sort();
    // Rows below: centre under parents.
    for (final g in gens.where((g) => g > 0)) {
      for (final u in rows[g]!) {
        final parentCenters = <double>[];
        for (final m in u.members) {
          final parents = groups[m]?.parents ?? data.parentsOf(m);
          for (final p in parents) {
            if (positionsX.containsKey(p) && gen[p] == g - 1) {
              parentCenters.add(centerOf(p));
            }
          }
        }
        if (parentCenters.isNotEmpty) {
          u.desired =
              parentCenters.reduce((a, b) => a + b) / parentCenters.length;
        }
      }
      _placeGroups(rows[g]!, groups, before);
      place(rows[g]!);
    }
    // Rows above: centre over children.
    for (final g in gens.where((g) => g < 0).toList().reversed) {
      final units = rows[g]!;
      for (final u in units) {
        final childCenters = <double>[];
        if (isGroup(u)) continue;
        for (final m in u.members) {
          for (final c in data.childrenOf(m)) {
            if (positionsX.containsKey(c) && gen[c] == g + 1) {
              childCenters.add(centerOf(c));
            }
          }
          for (final e in groups.entries) {
            if (e.value.parents.contains(m) &&
                gen[e.key] == g + 1 &&
                positionsX.containsKey(e.key)) {
              childCenters.add(centerOf(e.key));
            }
          }
        }
        if (childCenters.isNotEmpty) {
          u.desired =
              childCenters.reduce((a, b) => a + b) / childCenters.length;
        }
      }
      _placeGroups(units, groups, before);
      // Uncles / aunts without visible children: sit next to a sibling.
      for (final u in units.where((u) => !u.desired.isFinite && !isGroup(u))) {
        for (final m in u.members) {
          final sibs = data.siblingsOf(m);
          final sibUnit = units.where(
            (o) => o.desired.isFinite && o.members.any(sibs.contains),
          );
          if (sibUnit.isNotEmpty) {
            final older =
                data.compareByBirth(m, sibUnit.first.members.first) < 0;
            u.desired = sibUnit.first.desired + (older ? -0.5 : 0.5);
            break;
          }
        }
      }
      place(units);
    }

    // Normalise to positive coordinates.
    final minX = positionsX.values.fold<double>(double.infinity, math.min);
    final maxRight = positionsX.entries
        .map((e) => e.value + sizeOf(e.key).width)
        .fold<double>(-double.infinity, math.max);
    final minG = gens.first;
    final maxG = gens.last;
    // Rows are as tall as their tallest node (a box can be several cards
    // high).
    final rowTop = <int, double>{};
    var y = margin;
    for (var g = minG; g <= maxG; g++) {
      rowTop[g] = y;
      final tallest = positionsX.keys
          .where((id) => gen[id] == g)
          .map((id) => sizeOf(id).height)
          .fold<double>(cardSize.height, math.max);
      y += tallest + rowGap;
    }
    final width = (maxRight - minX) + margin * 2;
    final height = y - rowGap + margin;
    final positions = <String, Offset>{};
    for (final e in positionsX.entries) {
      var x = e.value - minX + margin;
      if (rtl) x = width - x - sizeOf(e.key).width;
      positions[e.key] = Offset(x, rowTop[gen[e.key]!]!);
    }

    // Edges.
    final spouseEdges = <SpouseEdge>[];
    for (final u in data.unions) {
      if (positions.containsKey(u.partnerA) &&
          positions.containsKey(u.partnerB) &&
          gen[u.partnerA] == gen[u.partnerB]) {
        spouseEdges.add(SpouseEdge(u.partnerA, u.partnerB, u.status));
      }
    }
    final familyEdges = <FamilyEdge>[];
    for (final e in groups.entries) {
      final parents = e.value.parents
          .where((p) => positions.containsKey(p) && gen[p] == gen[e.key]! - 1)
          .toList();
      if (parents.isNotEmpty) {
        familyEdges.add(FamilyEdge(parents, e.key, ParentKind.biological));
      }
    }
    for (final child in positions.keys) {
      if (groups.containsKey(child)) continue;
      final byKind = <ParentKind, List<String>>{};
      for (final l in data.parentLinksOf(child)) {
        if (positions.containsKey(l.parentId) &&
            gen[l.parentId] == gen[child]! - 1) {
          byKind.putIfAbsent(l.kind, () => []).add(l.parentId);
        }
      }
      for (final e in byKind.entries) {
        familyEdges.add(FamilyEdge(e.value, child, e.key));
      }
    }

    return TreeLayout(
      positions: positions,
      generation: gen,
      size: Size(width, height),
      cardSize: cardSize,
      spouseEdges: spouseEdges,
      familyEdges: familyEdges,
      groups: groups,
      sizes: sizes,
    );
  }
}
