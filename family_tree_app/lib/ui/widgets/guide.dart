import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../logic/kinship.dart';
import '../../models/models.dart';
import '../../state/settings_store.dart';
import '../common.dart';

/// "How to read and use the tree": shown on first launch and from the help
/// button. Also lets people pick the language up front.
Future<void> showGuide(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _GuideSheet(),
  );
  if (context.mounted) context.read<SettingsStore>().markGuideSeen();
}

class _GuideSheet extends StatelessWidget {
  const _GuideSheet();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = context.watch<SettingsStore>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget item(Widget sample, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: 72, child: Center(child: sample)),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
            ],
          ),
        );

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Text(text,
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: scheme.primary)),
        );

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(l.guidePillSample,
          style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700, color: scheme.primary)),
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.guideTitle,
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ar', label: Text('العربية')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {
                      s.locale?.languageCode ??
                          Localizations.localeOf(context).languageCode
                    },
                    onSelectionChanged: (v) => s.setLocale(Locale(v.first)),
                  ),
                  heading(l.guideReadTitle),
                  item(pill, l.guidePill),
                  item(
                    Container(
                      width: 40,
                      height: 28,
                      decoration: BoxDecoration(
                        color: focusBackground(context),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: scheme.primary, width: 3),
                      ),
                    ),
                    l.guideFocus,
                  ),
                  item(
                    Container(
                      width: 40,
                      height: 28,
                      decoration: BoxDecoration(
                        color: marriedInBackground(context, Gender.female),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    l.guideMarriedIn,
                  ),
                  heading(l.guideGroupsTitle),
                  for (final b in [
                    FamilyBranch.ancestor,
                    FamilyBranch.sibling,
                    FamilyBranch.descendant,
                    FamilyBranch.paternal,
                    FamilyBranch.maternal,
                  ])
                    item(
                      Container(
                        width: 40,
                        height: 28,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: branchColor(b), width: 3),
                        ),
                      ),
                      branchLabel(l, b),
                    ),
                  item(Icon(Icons.favorite, color: scheme.tertiary), l.guideMarriage),
                  item(Icon(Icons.heart_broken, color: scheme.tertiary),
                      l.guideDivorce),
                  item(
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.south, color: Color(0xFF2E7D6B)),
                        Icon(Icons.south, color: Color(0xFFC2185B)),
                      ],
                    ),
                    l.guideChildren,
                  ),
                  item(
                    Text('- - - -',
                        style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.secondary,
                            fontWeight: FontWeight.w900)),
                    l.guideDashed,
                  ),
                  heading(l.guideUseTitle),
                  item(const Icon(Icons.touch_app_outlined), l.guideTap),
                  item(const Icon(Icons.badge_outlined), l.guideTapFocus),
                  item(
                    const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.arrow_forward),
                      SizedBox(width: 4),
                      Icon(Icons.zoom_out_map),
                    ]),
                    l.guideBack,
                  ),
                  item(const Icon(Icons.back_hand_outlined), l.guideLongPress),
                  item(const Icon(Icons.add_location_alt), l.guideExtraFocus),
                  item(const Icon(Icons.open_with), l.guidePan),
                  item(const Icon(Icons.fullscreen), l.guideTreeOnly),
                  item(const Icon(Icons.unfold_more), l.guideLists),
                  item(const Icon(Icons.tune), l.guideOptions),
                  item(const Icon(Icons.diversity_3), l.guideCalculator),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(l.guideDone),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
