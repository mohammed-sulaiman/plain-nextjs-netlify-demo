import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../data/sample_data.dart';
import '../../logic/gedcom.dart';
import '../../models/models.dart';
import '../../state/account.dart';
import '../../state/settings_store.dart';
import '../../state/tree_store.dart';
import '../common.dart';
import '../widgets/display_options.dart';
import '../widgets/family_lists.dart';
import '../widgets/guide.dart';
import '../widgets/person_widgets.dart';
import '../widgets/tree_view.dart';
import 'map_screen.dart';
import 'person_detail_screen.dart';
import 'person_edit_screen.dart';
import 'relationship_screen.dart';
import 'sharing_screens.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _Menu {
  relationship,
  help,
  map,
  importGed,
  exportGed,
  exportPdf,
  exportPng,
  sample,
  removeSample,
  newTree,
  settings,
}

class _HomeScreenState extends State<HomeScreen> {
  final _treeKey = GlobalKey<FamilyTreeViewState>();
  final _captureKey = GlobalKey();

  /// Zoom / whole-tree buttons shown? null = default for the screen size.
  bool? _toolsOpen;

  /// "Tree only": hides the top bar and every floating control except the
  /// button that brings them back.
  bool _treeOnly = false;

  /// Family shown as lists (groups) instead of the tree drawing.


  @override
  void initState() {
    super.initState();
    // Opened from an invite link: go straight to the join screen.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // First launch: explain how to read and use the tree.
      if (!context.read<SettingsStore>().seenGuide) await showGuide(context);
      if (!mounted) return;
      final account = context.read<AccountController>();
      final code = account.pendingInvite;
      if (code == null) return;
      account.pendingInvite = null;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => JoinTreeScreen(initialCode: code)),
      );
    });
  }

  void _openDetails(String id) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => PersonDetailScreen(personId: id)),
  );

  Future<void> _personActions(String id) async {
    final store = treeOf(context);
    final p = store.data[id]!;
    final l = context.l10n;
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: PersonAvatar(person: p, size: 44),
                title: Text(
                  p.displayName.isEmpty ? l.unnamed : p.displayName,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                subtitle: Text(lineageOf(ctx, store.data, id)),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.center_focus_strong),
                title: Text(l.setAsFocus),
                onTap: () {
                  Navigator.pop(ctx);
                  store.setFocus(id);
                },
              ),
              if (id != store.focusId)
                store.extraFocus.contains(id)
                    ? ListTile(
                        leading: const Icon(Icons.push_pin_outlined),
                        title: Text(l.removeExtraFocus),
                        onTap: () {
                          Navigator.pop(ctx);
                          store.removeExtraFocus(id);
                        },
                      )
                    : ListTile(
                        leading: const Icon(Icons.push_pin),
                        title: Text(l.addAsExtraFocus),
                        subtitle: Text(l.addAsExtraFocusHint),
                        onTap: () {
                          Navigator.pop(ctx);
                          store.addExtraFocus(id);
                        },
                      ),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: Text(l.viewDetails),
                onTap: () {
                  Navigator.pop(ctx);
                  _openDetails(id);
                },
              ),
              if (store.canEdit) ...[
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(l.edit),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PersonEditScreen(person: p),
                      ),
                    );
                  },
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l.addRelative,
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in RelativeType.values)
                        ActionChip(
                          avatar: const Icon(Icons.person_add_alt, size: 18),
                          label: Text(relativeTypeLabel(l, t)),
                          onPressed: () {
                            Navigator.pop(ctx);
                            addRelativeFlow(context, id, t);
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _menu(_Menu m) async {
    final l = context.l10n;
    final store = treeOf(context);
    switch (m) {
      case _Menu.help:
        showGuide(context);
      case _Menu.relationship:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RelationshipScreen()),
        );
      case _Menu.map:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MapScreen()),
        );
      case _Menu.settings:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );
      case _Menu.sample:
        await _loadSample();
      case _Menu.removeSample:
        await _removeSample();
      case _Menu.newTree:
        await _startNewTree();
      case _Menu.exportGed:
        final text = Gedcom.export(store.data);
        await FilePicker.saveFile(
          fileName: 'family_tree.ged',
          bytes: utf8.encode(text),
          mimeType: 'text/plain',
        );
      case _Menu.importGed:
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['ged'],
        );
        if (file == null) return;
        final text = utf8.decode(
          await file.xFile.readAsBytes(),
          allowMalformed: true,
        );
        final imported = Gedcom.import(text);
        if (!mounted) return;
        if (imported.isEmpty) {
          context.snack(l.importEmpty);
          return;
        }
        final merge = store.data.isEmpty
            ? false
            : await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l.importTitle),
                  content: Text(l.importQuestion(imported.persons.length)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(l.importReplace),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l.importMerge),
                    ),
                  ],
                ),
              );
        if (merge == null) return;
        merge ? await store.merge(imported) : await store.replaceAll(imported);
        if (mounted) context.snack(l.importDone(imported.persons.length));
      case _Menu.exportPng:
      case _Menu.exportPdf:
        final png = await _captureTree();
        if (png == null) return;
        if (m == _Menu.exportPng) {
          await FilePicker.saveFile(
            fileName: 'family_tree.png',
            bytes: png,
            mimeType: 'image/png',
          );
        } else {
          final doc = pw.Document();
          final image = pw.MemoryImage(png);
          final w = image.width!.toDouble(), h = image.height!.toDouble();
          doc.addPage(
            pw.Page(
              pageFormat: PdfPageFormat(w, h, marginAll: 0),
              build: (_) => pw.Image(image),
            ),
          );
          await Printing.sharePdf(
            bytes: await doc.save(),
            filename: 'family_tree.pdf',
          );
        }
    }
  }

  Future<Uint8List?> _captureTree() async {
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final size = boundary.size;
    // Keep the bitmap within sensible memory limits for huge trees.
    final ratio = (6000 / (size.longestSide == 0 ? 1 : size.longestSide)).clamp(
      0.5,
      2.0,
    );
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  Future<void> _removeSample() async {
    final store = treeOf(context);
    final l = context.l10n;
    final ids = sampleIdsIn(store.data);
    if (ids.isEmpty) return;
    final own = store.data.persons.length - ids.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.removeSample),
        content: Text(own > 0 ? l.removeSampleKeep(own) : l.removeSampleAll),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.removeSample),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.removePersons(ids);
    if (mounted) context.snack(l.sampleRemoved);
  }

  Future<void> _startNewTree() async {
    final store = treeOf(context);
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.startNewTree),
        content: Text(l.startNewTreeConfirm(store.data.persons.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.deleteAll),
          ),
        ],
      ),
    );
    if (ok == true) await store.replaceAll(FamilyData());
  }

  Future<void> _loadSample() async {
    final store = treeOf(context);
    final sample = sampleFamily();
    store.data.isEmpty
        ? await store.replaceAll(sample)
        : await store.merge(sample);
    final ahmed = store.data.persons.values.where(
      (p) => p.givenName == 'أحمد' && p.familyName == 'الحسني',
    );
    if (ahmed.isNotEmpty) store.setFocus(ahmed.last.id, remember: false);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TreeStore>();
    final settings = context.watch<SettingsStore>();
    final hasSample = sampleIdsIn(store.data).isNotEmpty;
    // Phones in portrait or landscape (the short side is what matters).
    final narrow = MediaQuery.sizeOf(context).shortestSide < 600;
    final toolsOpen = _toolsOpen ?? !narrow;
    final account = context.watch<AccountController>();
    final l = context.l10n;
    final focus = store.focusId == null ? null : store.data[store.focusId!];
    final cloud = account.cloudTree;
    final treeName = cloud?.treeName;

    return PopScope(
      canPop: !store.canGoBack && !_treeOnly,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // Back first leaves "tree only", then returns to the previous focus.
        _treeOnly ? setState(() => _treeOnly = false) : store.goBack();
      },
      child: Scaffold(
        appBar: _treeOnly
            ? null
            : AppBar(
                title: cloud == null
                    ? Text(l.appTitle)
                    : InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TreesScreen(),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  treeName == null || treeName.isEmpty
                                      ? l.appTitle
                                      : treeName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.arrow_drop_down),
                              if (!store.canEdit) ...[
                                const SizedBox(width: 4),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.visibility_outlined,
                                    size: 16,
                                  ),
                                  label: Text(l.viewOnly),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                actions: [
                  if (!store.data.isEmpty)
                    // Whole tree, or siblings / uncles / aunts folded into
                    // one list card each.
                    IconButton(
                      tooltip: settings.foldGroups
                          ? l.showWholeTree
                          : l.foldGroupsIntoLists,
                      icon: Icon(
                        settings.foldGroups
                            ? Icons.unfold_more
                            : Icons.unfold_less,
                      ),
                      onPressed: () {
                        store.collapseAllGroups();
                        settings.setFoldGroups(!settings.foldGroups);
                      },
                    ),
                  // On phones the guide is in the ⋮ menu so the title fits.
                  if (!narrow)
                    IconButton(
                      tooltip: l.howToUse,
                      icon: const Icon(Icons.help_outline),
                      onPressed: () => showGuide(context),
                    ),
                  if (store.isCloud)
                    IconButton(
                      tooltip: l.shareTree,
                      icon: const Icon(Icons.group_add_outlined),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ShareTreeScreen(),
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: l.search,
                    icon: const Icon(Icons.search),
                    onPressed: store.data.isEmpty
                        ? null
                        : () async {
                            final id = await pickPerson(
                              context,
                              title: l.search,
                            );
                            if (id != null) store.setFocus(id);
                          },
                  ),
                  IconButton(
                    tooltip: l.displayOptions,
                    icon: const Icon(Icons.tune),
                    onPressed: () => showDisplayOptions(context),
                  ),
                  // On phones these two live in the ⋮ menu, so the title fits.
                  if (!narrow)
                    IconButton(
                      tooltip: l.relationshipCalculator,
                      icon: const Icon(Icons.diversity_3),
                      onPressed: store.data.isEmpty
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RelationshipScreen(),
                              ),
                            ),
                    ),
                  if (!narrow)
                    IconButton(
                      tooltip: l.familyMap,
                      icon: const Icon(Icons.map_outlined),
                      onPressed: store.data.isEmpty
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const MapScreen(),
                              ),
                            ),
                    ),
                  PopupMenuButton<_Menu>(
                    onSelected: _menu,
                    itemBuilder: (_) => [
                      if (narrow)
                        PopupMenuItem(
                          value: _Menu.help,
                          child: Text(l.howToUse),
                        ),
                      if (narrow && !store.data.isEmpty) ...[
                        PopupMenuItem(
                          value: _Menu.relationship,
                          child: Text(l.relationshipCalculator),
                        ),
                        PopupMenuItem(
                          value: _Menu.map,
                          child: Text(l.familyMap),
                        ),
                        const PopupMenuDivider(),
                      ],
                      if (store.canEdit)
                        PopupMenuItem(
                          value: _Menu.importGed,
                          child: Text(l.importGedcom),
                        ),
                      PopupMenuItem(
                        value: _Menu.exportGed,
                        child: Text(l.exportGedcom),
                      ),
                      PopupMenuItem(
                        value: _Menu.exportPdf,
                        child: Text(l.exportPdf),
                      ),
                      PopupMenuItem(
                        value: _Menu.exportPng,
                        child: Text(l.exportImage),
                      ),
                      if (store.canEdit && !hasSample)
                        PopupMenuItem(
                          value: _Menu.sample,
                          child: Text(l.loadSample),
                        ),
                      if (store.canEdit && hasSample)
                        PopupMenuItem(
                          value: _Menu.removeSample,
                          child: Text(l.removeSample),
                        ),
                      if (store.canEdit && !store.data.isEmpty)
                        PopupMenuItem(
                          value: _Menu.newTree,
                          child: Text(l.startNewTree),
                        ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: _Menu.settings,
                        child: Text(l.settings),
                      ),
                    ],
                  ),
                ],
              ),
        body: store.loading
            ? const Center(child: CircularProgressIndicator())
            : store.data.isEmpty
            ? _EmptyState(onSample: _loadSample, canEdit: store.canEdit)
            : Column(
                children: [
                  if (hasSample && store.canEdit && !_treeOnly)
                    _SampleBanner(onRemove: _removeSample),
                  Expanded(
                    child: Stack(
                            children: [
                              FamilyTreeView(
                                key: _treeKey,
                                captureKey: _captureKey,
                                // Tap: make this person the focus. Tap the focus
                                // again: open their details. Long-press: actions.
                                onPersonTap: (id) => id == store.focusId
                                    ? _openDetails(id)
                                    : store.setFocus(id),
                                onPersonLongPress: _personActions,
                                onOpenDetails: _openDetails,
                              ),
                              if (focus != null && !_treeOnly)
                                PositionedDirectional(
                                  start: narrow ? 8 : 12,
                                  top: narrow ? 8 : 12,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _FocusChip(
                                            compact: narrow,
                                            person: focus,
                                            onTap: () => _openDetails(focus.id),
                                          ),
                                          const SizedBox(width: 6),
                                          // Add more focus people: the tree then
                                          // shows all their families together.
                                          IconButton.filledTonal(
                                            tooltip: l.addFocus,
                                            visualDensity: narrow
                                                ? VisualDensity.compact
                                                : null,
                                            style: IconButton.styleFrom(
                                              backgroundColor: Theme.of(context)
                                                  .colorScheme
                                                  .secondaryContainer
                                                  .withValues(alpha: 0.7),
                                            ),
                                            icon: const Icon(
                                              Icons.add_location_alt,
                                            ),
                                            onPressed: () async {
                                              final id = await pickPerson(
                                                context,
                                                title: l.addFocus,
                                                exclude: {
                                                  focus.id,
                                                  ...store.extraFocus,
                                                },
                                              );
                                              if (id != null) {
                                                store.addExtraFocus(id);
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                      if (store.extraFocus.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        InputChip(
                                          visualDensity: VisualDensity.compact,
                                          avatar: const Icon(
                                            Icons.push_pin,
                                            size: 18,
                                          ),
                                          label: Text(
                                            l.extraFocusCount(
                                              store.extraFocus.length,
                                            ),
                                          ),
                                          deleteButtonTooltipMessage:
                                              l.clearExtraFocus,
                                          onDeleted: store.clearExtraFocus,
                                          onPressed: () => _treeKey.currentState
                                              ?.showWholeTree(),
                                        ),
                                      ],
                                      // Groups opened from their list card:
                                      // fold each back into its list.
                                      if (settings.foldGroups)
                                        for (final g in store.expandedGroups)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            child: ActionChip(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              tooltip: l.foldIntoList,
                                              avatar: const Icon(
                                                Icons.unfold_less,
                                                size: 18,
                                              ),
                                              label: Text(
                                                groupKeyTitle(context, g),
                                              ),
                                              onPressed: () => store
                                                  .setGroupExpanded(g, false),
                                            ),
                                          ),
                                    ],
                                  ),
                                ),
                              PositionedDirectional(
                                // Leaves room for the vertical scrollbar at the edge.
                                end: 24,
                                bottom: 96,
                                // Back stays visible; the view tools fold away
                                // behind one button so they don't cover the tree
                                // (folded by default on phones).
                                child: Column(
                                  children: [
                                    if (!_treeOnly) ...[
                                      if (store.canGoBack) ...[
                                        _RoundButton(
                                          icon:
                                              Directionality.of(context) ==
                                                  TextDirection.rtl
                                              ? Icons.arrow_forward
                                              : Icons.arrow_back,
                                          tooltip: l.previousFocus,
                                          onTap: store.goBack,
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                      if (toolsOpen) ...[
                                        _RoundButton(
                                          icon: Icons.zoom_out_map,
                                          tooltip: l.wholeTree,
                                          onTap: () => _treeKey.currentState
                                              ?.showWholeTree(),
                                        ),
                                        const SizedBox(height: 8),
                                        _RoundButton(
                                          icon: Icons.add,
                                          tooltip: l.zoomIn,
                                          onTap: () =>
                                              _treeKey.currentState?.zoom(1.25),
                                        ),
                                        const SizedBox(height: 8),
                                        _RoundButton(
                                          icon: Icons.remove,
                                          tooltip: l.zoomOut,
                                          onTap: () =>
                                              _treeKey.currentState?.zoom(0.8),
                                        ),
                                        const SizedBox(height: 8),
                                        _RoundButton(
                                          icon: Icons.my_location,
                                          tooltip: l.recenter,
                                          onTap: () =>
                                              _treeKey.currentState?.recenter(),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                      _RoundButton(
                                        icon: toolsOpen
                                            ? Icons.close
                                            : Icons.zoom_in_map,
                                        tooltip: toolsOpen
                                            ? l.hideTools
                                            : l.showTools,
                                        onTap: () => setState(
                                          () => _toolsOpen = !toolsOpen,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    // Hide / show everything that floats over the
                                    // tree (and the top bar).
                                    _RoundButton(
                                      icon: _treeOnly
                                          ? Icons.fullscreen_exit
                                          : Icons.fullscreen,
                                      tooltip: _treeOnly
                                          ? l.showControls
                                          : l.treeOnly,
                                      onTap: () => setState(
                                        () => _treeOnly = !_treeOnly,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
        floatingActionButton: store.data.isEmpty || !store.canEdit || _treeOnly
            ? null
            // A small round button on phones so it covers less of the tree.
            : narrow
            ? FloatingActionButton(
                tooltip: l.addPerson,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PersonEditScreen()),
                ),
                child: const Icon(Icons.person_add),
              )
            : FloatingActionButton.extended(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PersonEditScreen()),
                ),
                icon: const Icon(Icons.person_add),
                label: Text(l.addPerson),
              ),
      ),
    );
  }
}

/// Shown while the demo family is in the tree, so people know how to get
/// rid of it and start their own.
class _SampleBanner extends StatelessWidget {
  final VoidCallback onRemove;
  const _SampleBanner({required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    // Text on its own line and the button under it, so it fits phones.
    return Material(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: scheme.onTertiaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.sampleBanner,
                    style: TextStyle(color: scheme.onTertiaryContainer),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l.removeSample),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  // Semi-transparent so the tree shows through.
  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: tooltip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer
          .withValues(alpha: 0.55),
    ),
    icon: Icon(icon),
  );
}

class _FocusChip extends StatelessWidget {
  final Person person;
  final VoidCallback onTap;

  /// Phones: one smaller line, without the hint (the guide explains it).
  final bool compact;
  const _FocusChip({
    required this.person,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(24),
      color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.92),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: compact
              ? const EdgeInsetsDirectional.fromSTEB(4, 4, 10, 4)
              : const EdgeInsetsDirectional.fromSTEB(6, 6, 14, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PersonAvatar(person: person, size: compact ? 24 : 30),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l.focusLabel}: ${person.displayName}',
                    style: compact ? theme.textTheme.labelLarge : null,
                  ),
                  if (!compact)
                    Text(l.tapFocusHint, style: theme.textTheme.labelSmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onSample;
  final bool canEdit;
  const _EmptyState({required this.onSample, required this.canEdit});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_tree_outlined,
                size: 88,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l.emptyTitle,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                canEdit ? l.emptyBody : l.emptyViewOnly,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (canEdit) ...[
                FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PersonEditScreen()),
                  ),
                  icon: const Icon(Icons.person_add),
                  label: Text(l.addFirstPerson),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: onSample,
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(l.loadSample),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the edit screen for a new relative of [baseId].
Future<void> addRelativeFlow(
  BuildContext context,
  String baseId,
  RelativeType type,
) async {
  final store = treeOf(context);
  final l = context.l10n;
  final d = store.data;
  final base = d[baseId]!;

  if ((type == RelativeType.brother || type == RelativeType.sister) &&
      d.parentsOf(baseId, kinds: {ParentKind.biological}).isEmpty) {
    context.snack(l.needParentsForSibling);
    return;
  }

  String? otherParent;
  if (type == RelativeType.son || type == RelativeType.daughter) {
    final spouses = d.spousesOf(baseId);
    if (spouses.length == 1) {
      otherParent = spouses.first;
    } else if (spouses.length > 1) {
      otherParent = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(l.chooseOtherParent),
          children: [
            for (final s in spouses)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, s),
                child: Text(d[s]!.displayName),
              ),
          ],
        ),
      );
    }
  }

  final gender = switch (type) {
    RelativeType.father ||
    RelativeType.son ||
    RelativeType.husband ||
    RelativeType.brother => Gender.male,
    _ => Gender.female,
  };
  // Children and siblings inherit the family name along the paternal line.
  final inheritsFamily =
      type == RelativeType.brother ||
      type == RelativeType.sister ||
      type == RelativeType.father ||
      ((type == RelativeType.son || type == RelativeType.daughter) &&
          base.gender == Gender.male);
  final template = Person(
    id: store.newId(),
    givenName: '',
    gender: gender,
    familyName: inheritsFamily ? base.familyName : '',
    tribe: inheritsFamily ? base.tribe : '',
  );
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => PersonEditScreen(
        person: template,
        isNew: true,
        relativeOf: baseId,
        relativeType: type,
        otherParentId: otherParent,
      ),
    ),
  );
}
