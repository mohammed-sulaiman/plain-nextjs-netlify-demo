import '../models/models.dart';

/// Groups shown in the family-list view, in display order.
enum SummaryGroup {
  parents,
  spouses,
  siblings,
  children,
  grandchildren,
  grandparents,
  paternalUnclesAunts,
  maternalUnclesAunts,
  paternalCousins,
  maternalCousins,
  nephewsNieces,
}

class SummarySection {
  final SummaryGroup group;
  final List<String> ids;
  const SummarySection(this.group, this.ids);
}

/// The focus person's family as lists (siblings, uncles and aunts on each
/// side, cousins …), for trees too big to read on one screen. Empty groups
/// are left out. Each list is sorted by birth.
List<SummarySection> familySummary(FamilyData d, String focus) {
  if (d[focus] == null) return const [];
  const bio = {ParentKind.biological};

  List<String> sorted(Iterable<String> ids) {
    final list =
        ids.where((id) => id != focus && d[id] != null).toSet().toList()
          ..sort(d.compareByBirth);
    return list;
  }

  // Milk (nursing) children are not counted as cousins, nephews or
  // grandchildren: they are listed with their own parents.
  const kin = {ParentKind.biological, ParentKind.adoptive};
  List<String> childrenOfAll(Iterable<String> parents) => [
    for (final p in parents) ...d.childrenOf(p, kinds: kin),
  ];

  final parents = d.parentsOf(focus);
  final father = d.fatherOf(focus);
  final mother = d.motherOf(focus);
  final siblings = d.siblingsOf(focus);
  final children = d.childrenOf(focus);
  final paternalUA = father == null ? <String>[] : d.siblingsOf(father);
  final maternalUA = mother == null ? <String>[] : d.siblingsOf(mother);

  final sections = <SummaryGroup, List<String>>{
    SummaryGroup.parents: sorted(parents),
    SummaryGroup.spouses: sorted(d.spousesOf(focus)),
    SummaryGroup.siblings: sorted(siblings),
    SummaryGroup.children: sorted(children),
    SummaryGroup.grandchildren: sorted(childrenOfAll(children)),
    SummaryGroup.grandparents: sorted([
      for (final p in d.parentsOf(focus, kinds: bio))
        ...d.parentsOf(p, kinds: bio),
    ]),
    SummaryGroup.paternalUnclesAunts: sorted(paternalUA),
    SummaryGroup.maternalUnclesAunts: sorted(maternalUA),
    SummaryGroup.paternalCousins: sorted(childrenOfAll(paternalUA)),
    SummaryGroup.maternalCousins: sorted(childrenOfAll(maternalUA)),
    SummaryGroup.nephewsNieces: sorted(childrenOfAll(siblings)),
  };
  return [
    for (final g in SummaryGroup.values)
      if (sections[g]!.isNotEmpty) SummarySection(g, sections[g]!),
  ];
}
