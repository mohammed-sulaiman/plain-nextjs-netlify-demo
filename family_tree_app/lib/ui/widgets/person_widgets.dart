import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../logic/text_search.dart';
import '../../models/models.dart';
import '../../services/cloud.dart';
import '../../logic/kinship.dart';
import '../../state/settings_store.dart';
import '../../state/tree_store.dart';
import '../common.dart';

class PersonAvatar extends StatefulWidget {
  final Person person;
  final double size;
  const PersonAvatar({super.key, required this.person, this.size = 48});

  @override
  State<PersonAvatar> createState() => _PersonAvatarState();
}

class _PersonAvatarState extends State<PersonAvatar> {
  late Future<Object?> _future;

  @override
  void initState() {
    super.initState();
    _future = PhotoResolver.resolve(widget.person.photo);
  }

  @override
  void didUpdateWidget(PersonAvatar old) {
    super.didUpdateWidget(old);
    if (old.person.photo != widget.person.photo) {
      _future = PhotoResolver.resolve(widget.person.photo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    final initials = p.givenName.isEmpty ? '?' : p.givenName.characters.first;
    final scheme = Theme.of(context).colorScheme;
    final fallback = CircleAvatar(
      radius: widget.size / 2,
      backgroundColor: Color.alphaBlend(
        scheme.onSurface.withValues(alpha: 0.08),
        genderColor(context, p.gender),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: widget.size * 0.4,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
    if (p.photo == null) return fallback;
    return FutureBuilder<Object?>(
      future: _future,
      builder: (context, snap) {
        final v = snap.data;
        ImageProvider? img;
        if (v is Uint8List) img = MemoryImage(v);
        if (v is String) img = NetworkImage(v);
        if (img == null) return fallback;
        return CircleAvatar(
          radius: widget.size / 2,
          backgroundColor: genderColor(context, p.gender),
          backgroundImage: img,
        );
      },
    );
  }
}

/// Card height for the tree depends on which fields are shown.
double cardHeightFor(Set<CardField> fields) {
  var h = 16.0 + 26; // padding + name (+ slack)
  if (fields.contains(CardField.photo)) h += 62;
  if (fields.contains(CardField.relation)) h += 30;
  final textFields = fields
      .where((f) => f != CardField.photo && f != CardField.relation)
      .length;
  h += textFields * 17;
  return h;
}

const double cardWidth = 156;

class PersonCard extends StatelessWidget {
  final Person person;
  final bool isFocus;

  /// How this person is related to the focus person, e.g. "الأب".
  final String? relationLabel;

  /// Joined the family by marriage: drawn lighter and without a frame.
  final bool marriedIn;

  /// Part of the family relative to the focus; colours the frame and label.
  final FamilyBranch? branch;

  /// One of the additional focus people (see TreeStore.extraFocus).
  final bool isExtraFocus;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const PersonCard({
    super.key,
    required this.person,
    this.isFocus = false,
    this.relationLabel,
    this.marriedIn = false,
    this.branch,
    this.isExtraFocus = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final fields = context.watch<SettingsStore>().cardFields;
    final data = context.watch<TreeStore>().data;
    final l = context.l10n;
    final dates = context.dates;
    final theme = Theme.of(context);
    final p = person;

    final lines = <String>[];
    for (final f in CardField.values) {
      if (!fields.contains(f)) continue;
      String? t;
      switch (f) {
        case CardField.photo:
        case CardField.relation:
          continue;
        case CardField.lineage:
          final lin = lineageOf(context, data, p.id, depth: 2, family: false);
          t = lin == p.givenName ? null : lin;
        case CardField.age:
          t = ageText(l, p);
        case CardField.birthDate:
          t = p.birthDate == null ? null : l.bornShort(dates.year(p.birthDate));
        case CardField.deathDate:
          t = p.deathDate == null ? null : l.diedShort(dates.year(p.deathDate));
        case CardField.birthPlace:
          t = p.birthPlace.isEmpty ? null : p.birthPlace;
        case CardField.residence:
          t = p.currentResidence?.place;
        case CardField.tribe:
          t = p.tribe.isEmpty ? null : p.tribe;
        case CardField.kunya:
          t = p.kunya.isEmpty ? null : p.kunya;
      }
      lines.add(t ?? '');
    }

    // People who married into the family are drawn lighter and without a
    // frame; the family's own members get a frame in their branch colour
    // (paternal side, maternal side, siblings …) so groups stand out.
    final faded = marriedIn && !isFocus;
    final groupColor = branch == null
        ? theme.colorScheme.primary
        : branchColor(branch!);
    final border = isFocus
        ? Border.all(color: theme.colorScheme.primary, width: 3.5)
        : isExtraFocus
        ? Border.all(color: theme.colorScheme.primary, width: 2.5)
        : marriedIn
        ? Border.all(color: Colors.transparent, width: 2.5)
        : Border.all(color: groupColor, width: 2.5);
    final background = isFocus || isExtraFocus
        ? focusBackground(context)
        : faded
        ? marriedInBackground(context, p.gender)
        : genderColor(context, p.gender);
    // Text stays fully readable for everyone.
    const Color? textColor = null;

    return Semantics(
      button: true,
      label: [p.displayName, ?relationLabel].join('، '),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Ink(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(14),
              border: border,
              boxShadow: isFocus
                  ? [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.35,
                        ),
                        blurRadius: 14,
                      ),
                    ]
                  : const [],
            ),
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (fields.contains(CardField.relation))
                  Container(
                    height: 24,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: isFocus
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isExtraFocus) ...[
                          Icon(
                            Icons.push_pin,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Flexible(
                          child: Text(
                            relationLabel ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isFocus
                                  ? theme.colorScheme.onPrimary
                                  : groupColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (fields.contains(CardField.photo)) ...[
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Opacity(
                        opacity: 1,
                        child: PersonAvatar(person: p, size: 56),
                      ),
                      if (p.isDeceased)
                        PositionedDirectional(
                          end: -4,
                          bottom: -2,
                          child: Icon(
                            Icons.local_florist,
                            size: 16,
                            color: theme.colorScheme.outline,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  p.displayName.isEmpty ? l.unnamed : p.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: textColor,
                  ),
                ),
                for (final t in lines)
                  SizedBox(
                    height: 17,
                    child: Text(
                      t,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: textColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Searchable dialog for picking a person from the tree.
Future<String?> pickPerson(
  BuildContext context, {
  String? title,
  Set<String> exclude = const {},
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PersonPickerDialog(title: title, exclude: exclude),
  );
}

class _PersonPickerDialog extends StatefulWidget {
  final String? title;
  final Set<String> exclude;
  const _PersonPickerDialog({this.title, required this.exclude});

  @override
  State<_PersonPickerDialog> createState() => _PersonPickerDialogState();
}

class _PersonPickerDialogState extends State<_PersonPickerDialog> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final data = context.watch<TreeStore>().data;
    final l = context.l10n;
    // Arabic-aware: ignores diacritics, alef/hamza forms, ة/ه, ى/ي and
    // Arabic-Indic digits (see normalizeArabic).
    final q = normalizeArabic(_q);
    final list =
        data.persons.values.where((p) => !widget.exclude.contains(p.id)).where((
          p,
        ) {
          if (q.isEmpty) return true;
          final hay = normalizeArabic(
            '${lineageOf(context, data, p.id)} ${p.kunya} ${p.nickname} ${p.tribe} ${p.birthDate?.year ?? ''}',
          );
          return hay.contains(q);
        }).toList()..sort((a, b) => a.givenName.compareTo(b.givenName));

    return AlertDialog(
      title: Text(widget.title ?? l.choosePerson),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: 420,
        height: 460,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l.searchHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Text(l.noResults))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final p = list[i];
                        return ListTile(
                          leading: PersonAvatar(person: p, size: 36),
                          title: Text(
                            p.displayName.isEmpty ? l.unnamed : p.displayName,
                          ),
                          subtitle: Text(
                            lineageOf(context, data, p.id, depth: 3),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => Navigator.pop(context, p.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}
