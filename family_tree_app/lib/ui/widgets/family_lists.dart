import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../logic/kinship.dart';
import '../../logic/relationship_names.dart';
import '../../logic/summary.dart';
import '../../logic/tree_layout.dart';
import '../../state/tree_store.dart';
import '../common.dart';
import 'person_widgets.dart';

String summaryGroupLabel(AppLocalizations l, SummaryGroup g) => switch (g) {
  SummaryGroup.parents => l.groupParents,
  SummaryGroup.spouses => l.groupSpouses,
  SummaryGroup.siblings => l.groupSiblings,
  SummaryGroup.children => l.groupChildren,
  SummaryGroup.grandchildren => l.groupGrandchildren,
  SummaryGroup.grandparents => l.groupGrandparents,
  SummaryGroup.paternalUnclesAunts => l.groupPaternalUnclesAunts,
  SummaryGroup.maternalUnclesAunts => l.groupMaternalUnclesAunts,
  SummaryGroup.paternalCousins => l.groupPaternalCousins,
  SummaryGroup.maternalCousins => l.groupMaternalCousins,
  SummaryGroup.nephewsNieces => l.groupNephewsNieces,
};

/// "Siblings", or "Siblings (Ikram)" for the family of another focus
/// person.
String groupTitle(BuildContext context, LayoutGroup group) {
  final store = context.read<TreeStore>();
  final label = summaryGroupLabel(context.l10n, group.group);
  if (group.owner == store.focusId) return label;
  return '$label (${store.data[group.owner]?.givenName ?? ''})';
}

/// Title of the group a [groupKey] names, for the "fold back" chips.
String groupKeyTitle(BuildContext context, String key) {
  final i = key.lastIndexOf('|');
  final g = SummaryGroup.values.byName(key.substring(i + 1));
  return groupTitle(
    context,
    LayoutGroup(key.substring(0, i), g, const [], const []),
  );
}

/// Same colours as the card frames of each part of the family.
FamilyBranch groupBranch(SummaryGroup g) => switch (g) {
  SummaryGroup.parents || SummaryGroup.grandparents => FamilyBranch.ancestor,
  SummaryGroup.children ||
  SummaryGroup.grandchildren => FamilyBranch.descendant,
  SummaryGroup.siblings || SummaryGroup.nephewsNieces => FamilyBranch.sibling,
  SummaryGroup.paternalUnclesAunts ||
  SummaryGroup.paternalCousins => FamilyBranch.paternal,
  SummaryGroup.maternalUnclesAunts ||
  SummaryGroup.maternalCousins => FamilyBranch.maternal,
  SummaryGroup.spouses => FamilyBranch.other,
};

const _headerHeight = 40.0;
const _rowHeight = 28.0;

/// A folded group of the focus person's family (siblings, uncles and aunts
/// on one side) drawn in the tree as one card with a short list of names.
/// Tapping a name opens that person; ⇕ shows the group as tree cards.
class GroupListCard extends StatelessWidget {
  final LayoutGroup group;
  final Size size;
  final void Function(String id) onOpenDetails;

  const GroupListCard({
    super.key,
    required this.group,
    required this.size,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.read<TreeStore>();
    final d = store.data;
    final l = context.l10n;
    final theme = Theme.of(context);
    final color = branchColor(groupBranch(group.group));
    final members = group.members;

    // As many names as fit; the last line becomes "and N more".
    final fit = ((size.height - _headerHeight - 6) / _rowHeight).floor().clamp(
      1,
      99,
    );
    final shown = members.length <= fit ? members.length : fit - 1;
    final more = members.length - shown;

    Widget row({required Widget child, required VoidCallback onTap}) => InkWell(
      onTap: onTap,
      child: SizedBox(
        height: _rowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: child,
          ),
        ),
      ),
    );

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _headerHeight,
            child: Material(
              color: color.withValues(alpha: 0.12),
              child: InkWell(
                onTap: () => showGroupSheet(context, group, onOpenDetails),
                child: Row(
                  children: [
                    const SizedBox(width: 6),
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: color,
                      child: Text(
                        '${members.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        groupTitle(context, group),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l.expandInTree,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      iconSize: 20,
                      color: color,
                      icon: const Icon(Icons.unfold_more),
                      onPressed: () => store.setGroupExpanded(group.key, true),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          for (final id in members.take(shown))
            row(
              onTap: () => onOpenDetails(id),
              child: Text(
                d[id]!.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
              ),
            ),
          if (more > 0)
            row(
              onTap: () => showGroupSheet(context, group, onOpenDetails),
              child: Text(
                l.moreNames(more),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The whole group as a list (name, relation, age); tapping opens a person.
Future<void> showGroupSheet(
  BuildContext context,
  LayoutGroup group,
  void Function(String id) onOpenDetails,
) {
  final store = context.read<TreeStore>();
  final d = store.data;
  final l = context.l10n;
  final focus = store.focusId!;
  final namer = RelationshipNamer.forLocale(
    Localizations.localeOf(context).languageCode,
  );
  final calc = KinshipCalculator(d);
  String relation(String id) =>
      namer.name(calc.relation(focus, id), d).split(' — ').first;
  final color = branchColor(groupBranch(group.group));

  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                '${groupTitle(context, group)} (${group.members.length})',
                style: Theme.of(sheet).textTheme.titleMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w800),
              ),
              trailing: TextButton.icon(
                icon: const Icon(Icons.unfold_more),
                label: Text(l.expandInTree),
                onPressed: () {
                  Navigator.pop(sheet);
                  store.setGroupExpanded(group.key, true);
                },
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final id in group.members)
                    ListTile(
                      leading: PersonAvatar(person: d[id]!, size: 40),
                      title: Text(d[id]!.displayName),
                      subtitle: Text(
                        [relation(id), ?ageText(l, d[id]!)].join(' • '),
                      ),
                      onTap: () {
                        Navigator.pop(sheet);
                        onOpenDetails(id);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// An opened group: everyone's full card in a grid inside one box (rather
/// than a wide row), with a button to fold it back into a list.
class GroupBoxCard extends StatelessWidget {
  final LayoutGroup group;
  final Size cardSize;
  final Widget Function(String id) cardFor;

  const GroupBoxCard({
    super.key,
    required this.group,
    required this.cardSize,
    required this.cardFor,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.read<TreeStore>();
    final l = context.l10n;
    final theme = Theme.of(context);
    final color = branchColor(groupBranch(group.group));
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: boxHeader - 4,
            child: Row(
              children: [
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 12,
                  backgroundColor: color,
                  child: Text(
                    '${group.members.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    groupTitle(context, group),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: color,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.unfold_less, size: 20),
                  label: Text(l.foldIntoList),
                  onPressed: () => store.setGroupExpanded(group.key, false),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
          for (var i = 0; i < group.members.length; i++)
            Positioned.fromRect(
              rect: boxCardOffset(group, i, cardSize, rtl: rtl) & cardSize,
              child: cardFor(group.members[i]),
            ),
        ],
      ),
    );
  }
}
