import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../logic/kinship.dart';
import '../../logic/relationship_names.dart';
import '../../logic/summary.dart';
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

/// Same colours as the card frames of each part of the family.
FamilyBranch _branchOf(SummaryGroup g) => switch (g) {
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

/// Close family starts open; larger groups start folded with a preview.
const _openByDefault = {
  SummaryGroup.parents,
  SummaryGroup.spouses,
  SummaryGroup.siblings,
  SummaryGroup.children,
};

/// The focus person's family as expandable lists — easier to read than a
/// tree that is much larger than the screen.
class FamilyListView extends StatelessWidget {
  final void Function(String id) onOpenDetails;
  const FamilyListView({super.key, required this.onOpenDetails});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TreeStore>();
    final d = store.data;
    final l = context.l10n;
    final theme = Theme.of(context);
    final focusId = store.focusId;
    final focus = focusId == null ? null : d[focusId];
    if (focus == null) return const SizedBox.shrink();

    final sections = familySummary(d, focus.id);
    final namer = RelationshipNamer.forLocale(
      Localizations.localeOf(context).languageCode,
    );
    final calc = KinshipCalculator(d);
    String relation(String id) =>
        namer.name(calc.relation(focus.id, id), d).split(' — ').first;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          children: [
            Card(
              color: focusBackground(context),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: PersonAvatar(person: focus, size: 52),
                title: Text(
                  focus.displayName,
                  style: theme.textTheme.titleLarge,
                ),
                subtitle: Text(lineageOf(context, d, focus.id)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onOpenDetails(focus.id),
              ),
            ),
            if (sections.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l.noRelativesYet, textAlign: TextAlign.center),
              ),
            for (final s in sections)
              _GroupCard(
                // A new focus resets which groups are open.
                key: ValueKey('${focus.id}|${s.group.name}'),
                section: s,
                relation: relation,
                onOpenDetails: onOpenDetails,
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final SummarySection section;
  final String Function(String id) relation;
  final void Function(String id) onOpenDetails;

  const _GroupCard({
    super.key,
    required this.section,
    required this.relation,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.read<TreeStore>();
    final d = store.data;
    final l = context.l10n;
    final theme = Theme.of(context);
    final color = branchColor(_branchOf(section.group));
    final names = section.ids.map((id) => d[id]!.givenName).toList();
    final preview = names.length <= 5
        ? names.join('، ')
        : '${names.take(5).join('، ')}…';

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.6), width: 1.5),
      ),
      child: ExpansionTile(
        initiallyExpanded: _openByDefault.contains(section.group),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(
            '${section.ids.length}',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ),
        title: Text(
          summaryGroupLabel(l, section.group),
          style: theme.textTheme.titleMedium?.copyWith(color: color),
        ),
        subtitle: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
        children: [
          for (final id in section.ids)
            ListTile(
              leading: PersonAvatar(person: d[id]!, size: 40),
              title: Text(d[id]!.displayName),
              subtitle: Text([relation(id), ?ageText(l, d[id]!)].join(' • ')),
              onTap: () => onOpenDetails(id),
              trailing: IconButton(
                tooltip: l.setAsFocus,
                icon: const Icon(Icons.center_focus_strong),
                onPressed: () => store.setFocus(id),
              ),
            ),
        ],
      ),
    );
  }
}
