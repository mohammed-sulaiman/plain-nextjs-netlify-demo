import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import '../../logic/kinship.dart';
import '../../logic/lineage.dart';
import '../../logic/relationship_names.dart';
import '../../logic/tree_layout.dart';
import '../../models/models.dart';
import '../../state/settings_store.dart';
import '../../state/tree_store.dart';
import '../common.dart';
import 'family_lists.dart';
import 'person_widgets.dart';

/// Pan/zoom family tree centred on the focus person.
class FamilyTreeView extends StatefulWidget {
  final void Function(String personId) onPersonTap;
  final void Function(String personId) onPersonLongPress;

  /// Opens a person's details (from a name in a folded group list).
  final void Function(String personId) onOpenDetails;

  /// Wraps the full tree canvas so it can be exported as an image.
  final GlobalKey? captureKey;

  const FamilyTreeView({
    super.key,
    required this.onPersonTap,
    required this.onPersonLongPress,
    required this.onOpenDetails,
    this.captureKey,
  });

  @override
  State<FamilyTreeView> createState() => FamilyTreeViewState();
}

class FamilyTreeViewState extends State<FamilyTreeView>
    with SingleTickerProviderStateMixin {
  final _controller = TransformationController();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  Animation<Matrix4>? _matrixAnim;
  String? _centeredOn;
  Size _viewport = Size.zero;
  TreeLayout? _layout;

  /// Smallest zoom the tree opens at (it zooms out to show more of it).
  static const _minFitScale = 0.55;

  /// Zooming out stops a little past the point where the whole tree fits.
  double _minScaleFor(TreeLayout layout) {
    if (layout.size.isEmpty || _viewport.isEmpty) return 0.15;
    final fit = math.min(
      _viewport.width / layout.size.width,
      _viewport.height / layout.size.height,
    );
    return math.min(0.15, fit * 0.8).clamp(0.02, 0.15).toDouble();
  }

  /// Empty space allowed around the tree when panning.
  static const _margin = 400.0;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      if (_matrixAnim != null) _controller.value = _matrixAnim!.value;
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(Matrix4 target, {bool animate = true}) {
    if (!animate) {
      _controller.value = target;
      return;
    }
    _matrixAnim = Matrix4Tween(
      begin: _controller.value,
      end: target,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeInOutCubic));
    _anim.forward(from: 0);
  }

  /// Smoothly brings the focus person to the middle of the viewport.
  void recenter({bool animate = true, bool fit = false}) {
    final layout = _layout;
    final focus = context.read<TreeStore>().focusId;
    if (layout == null ||
        focus == null ||
        !layout.positions.containsKey(focus)) {
      return;
    }
    final rect = layout.rectOf(focus);
    // On first show, zoom out so as much of the tree as possible is visible.
    final fitScale = math.min(
      _viewport.width / layout.size.width,
      _viewport.height / layout.size.height,
    );
    final scale = fit
        ? fitScale.clamp(_minFitScale, 1.0)
        : _controller.value.getMaxScaleOnAxis().clamp(0.5, 1.2);
    // Centre the focus person, but never leave the start of the tree cut
    // off (e.g. the top generation above the screen) when there is room.
    double axis(
      double viewport,
      double content,
      double focusCenter,
      double factor,
    ) {
      final w = content * scale;
      if (w <= viewport) return (viewport - w) / 2;
      final t = viewport / factor - focusCenter * scale;
      return t.clamp(viewport - w, 0.0);
    }

    _animateTo(
      Matrix4.identity()
        ..translateByDouble(
          axis(_viewport.width, layout.size.width, rect.center.dx, 2),
          axis(_viewport.height, layout.size.height, rect.center.dy, 2.6),
          0,
          1,
        )
        ..scaleByDouble(scale, scale, scale, 1),
      animate: animate,
    );
  }

  /// Zooms out so the whole drawn tree fits on screen.
  void showWholeTree() {
    final layout = _layout;
    if (layout == null || layout.size.isEmpty) return;
    final scale = math
        .min(
          _viewport.width / layout.size.width,
          _viewport.height / layout.size.height,
        )
        .clamp(_minScaleFor(layout), 1.0);
    _animateTo(
      Matrix4.identity()
        ..translateByDouble(
          (_viewport.width - layout.size.width * scale) / 2,
          math.max(0, (_viewport.height - layout.size.height * scale) / 2),
          0,
          1,
        )
        ..scaleByDouble(scale, scale, scale, 1),
    );
  }

  void zoom(double factor) {
    final c = Offset(_viewport.width / 2, _viewport.height / 2);
    final m = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(factor, factor, factor, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
    _controller.value = m * _controller.value;
  }

  /// Moves the view to translation [t] (screen pixels), kept within the
  /// tree plus a margin.
  void _setTranslation(Offset t) {
    final layout = _layout;
    if (layout == null) return;
    final m = _controller.value;
    final scale = m.getMaxScaleOnAxis();
    double clampAxis(double v, double viewport, double content) {
      final lo = viewport - content * scale - _margin;
      return v.clamp(math.min(lo, _margin), _margin);
    }

    _anim.stop();
    _controller.value = Matrix4.identity()
      ..translateByDouble(
        clampAxis(t.dx, _viewport.width, layout.size.width),
        clampAxis(t.dy, _viewport.height, layout.size.height),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, scale, 1);
  }

  /// Current zoom factor and pan offset (exposed for tests).
  @visibleForTesting
  double get currentScale => _controller.value.getMaxScaleOnAxis();
  @visibleForTesting
  Offset get currentTranslation => _translation;

  Offset get _translation {
    final t = _controller.value.getTranslation();
    return Offset(t.x, t.y);
  }

  /// Mouse wheel scrolls (Shift = sideways); Ctrl/⌘ + wheel zooms.
  /// Trackpads are left to InteractiveViewer, which already pans with them.
  ///
  /// InteractiveViewer zooms on every wheel event itself. This listener sits
  /// below it, so it sees the event first: it remembers the view, and once
  /// all handlers have run (the resolver callback) puts the zoom back and
  /// scrolls instead. Pinch-to-zoom keeps InteractiveViewer's defaults.
  void _onPointerSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.kind == PointerDeviceKind.trackpad) {
      return;
    }
    final before = _controller.value.clone();
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      _controller.value = before;
      final keys = HardwareKeyboard.instance;
      var d = (event as PointerScrollEvent).scrollDelta;
      if (keys.isControlPressed || keys.isMetaPressed) {
        zoom(math.exp(-d.dy / 200).clamp(0.5, 2.0));
        return;
      }
      if (keys.isShiftPressed) d = Offset(d.dy, d.dx);
      _setTranslation(_translation - d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TreeStore>();
    final settings = context.watch<SettingsStore>();
    final focus = store.focusId;
    if (focus == null) return const SizedBox.shrink();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final cardSize = Size(cardWidth, cardHeightFor(settings.cardFields));
    final colors = Theme.of(context).colorScheme;
    final showLabels = settings.cardFields.contains(CardField.relation);

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.biggest;
        // A group (siblings, children, uncles and aunts …) becomes one list
        // card when its cards would not fit across the screen at the
        // zoomed-out level the tree opens at.
        const spouseGap = 44.0;
        final foldAbove = math.max(
          2,
          (_viewport.width / _minFitScale / (cardSize.width + spouseGap))
              .floor(),
        );
        final layout = TreeLayoutEngine(
          store.data,
          scope: settings.scope,
          cardSize: cardSize,
          spouseGap: spouseGap,
          unitGap: 40,
          familyGap: 110,
          fold: settings.foldGroups ? foldableGroups : const {},
          expanded: store.expandedGroups,
          foldAbove: foldAbove,
          boxColumns: foldAbove.clamp(2, 4),
        ).layout(focus, rtl: rtl, extraFocus: store.extraFocus);
        _layout = layout;
        final info = relationInfo(context, store.data, focus, [
          ...layout.personIds,
          for (final g in layout.groups.values)
            if (g.boxed) ...g.members,
        ]);
        Widget personCard(String id) => PersonCard(
          person: store.data[id]!,
          isFocus: id == focus,
          isExtraFocus: store.extraFocus.contains(id),
          marriedIn: isMarriedIn(store.data, id),
          relationLabel: showLabels ? info[id]?.label : null,
          branch: info[id]?.branch,
          onTap: () => widget.onPersonTap(id),
          onLongPress: () => widget.onPersonLongPress(id),
        );
        final extras = store.extraFocus.toList()..sort();
        final key = '$focus|${extras.join(',')}|${layout.size}';
        if (_centeredOn != key) {
          final first = _centeredOn == null;
          _centeredOn = key;
          // With several focus people, show the whole combined tree.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            extras.isEmpty
                ? recenter(animate: !first, fit: first)
                : showWholeTree();
          });
        }
        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _controller,
              constrained: false,
              // Far enough out to see the whole tree, however wide.
              minScale: _minScaleFor(layout),
              maxScale: 2.5,
              boundaryMargin: const EdgeInsets.all(_margin),
              onInteractionStart: (_) => _anim.stop(),
              child: Listener(
                onPointerSignal: _onPointerSignal,
                child: RepaintBoundary(
                  key: widget.captureKey,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: layout.size.width,
                    height: layout.size.height,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _EdgePainter(
                              layout,
                              colors,
                              Theme.of(context).scaffoldBackgroundColor,
                            ),
                          ),
                        ),
                        for (final e in layout.positions.entries)
                          Positioned(
                            key: ValueKey(e.key),
                            left: e.value.dx,
                            top: e.value.dy,
                            width: layout.rectOf(e.key).width,
                            height: layout.rectOf(e.key).height,
                            child: switch (layout.groups[e.key]) {
                              final g? when g.boxed => GroupBoxCard(
                                group: g,
                                cardSize: cardSize,
                                cardFor: personCard,
                              ),
                              final g? => GroupListCard(
                                group: g,
                                size: cardSize,
                                onOpenDetails: widget.onOpenDetails,
                              ),
                              null => personCard(e.key),
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _TreeScrollbars(
              controller: _controller,
              contentSize: layout.size,
              viewport: _viewport,
              rtl: rtl,
              onScrollTo: _setTranslation,
            ),
          ],
        );
      },
    );
  }
}

/// Draggable vertical and horizontal scrollbars for the pan/zoom canvas.
class _TreeScrollbars extends StatelessWidget {
  final TransformationController controller;
  final Size contentSize;
  final Size viewport;
  final bool rtl;
  final ValueChanged<Offset> onScrollTo;

  const _TreeScrollbars({
    required this.controller,
    required this.contentSize,
    required this.viewport,
    required this.rtl,
    required this.onScrollTo,
  });

  static const _thickness = 10.0;
  static const _inset = 3.0;
  static const _minThumb = 48.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final m = controller.value;
        final scale = m.getMaxScaleOnAxis();
        final t = m.getTranslation();
        final children = <Widget>[];

        // One bar: track length, content length on screen, and offset.
        Widget? bar({required bool vertical}) {
          final track =
              (vertical ? viewport.height : viewport.width) -
              _thickness -
              _inset * 3;
          final content =
              (vertical ? contentSize.height : contentSize.width) * scale;
          final view = vertical ? viewport.height : viewport.width;
          if (content <= view + 1 || track <= _minThumb) return null;
          final thumb = math.max(_minThumb, track * view / content);
          final scrollable = content - view;
          final offset = -(vertical ? t.y : t.x);
          final pos = (offset / scrollable).clamp(0.0, 1.0) * (track - thumb);
          void dragBy(double delta) {
            final next = (pos + delta).clamp(0.0, track - thumb);
            final contentOffset = next / (track - thumb) * scrollable;
            onScrollTo(
              vertical
                  ? Offset(t.x, -contentOffset)
                  : Offset(-contentOffset, t.y),
            );
          }

          final thumbBox = Container(
            width: vertical ? _thickness : thumb,
            height: vertical ? thumb : _thickness,
            decoration: BoxDecoration(
              color: colors.onSurface.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(_thickness),
            ),
          );
          final gesture = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: vertical ? (d) => dragBy(d.delta.dy) : null,
            onHorizontalDragUpdate: vertical ? null : (d) => dragBy(d.delta.dx),
            child: Padding(
              // A wider invisible touch target around the thin bar.
              padding: const EdgeInsets.all(6),
              child: thumbBox,
            ),
          );
          return vertical
              ? Positioned(
                  top: _inset + pos - 6,
                  left: rtl ? _inset - 6 : null,
                  right: rtl ? null : _inset - 6,
                  child: gesture,
                )
              : Positioned(
                  left: _inset + pos - 6,
                  bottom: _inset - 6,
                  child: gesture,
                );
        }

        for (final v in [true, false]) {
          final b = bar(vertical: v);
          if (b != null) children.add(b);
        }
        return Stack(children: children);
      },
    );
  }
}

/// For every visible person: how they are related to [focus] ("Father",
/// "Aunt" …) and which part of the family they belong to.
Map<String, ({String? label, FamilyBranch branch})> relationInfo(
  BuildContext context,
  FamilyData data,
  String focus,
  Iterable<String> ids,
) {
  final l = context.l10n;
  final namer = RelationshipNamer.forLocale(
    Localizations.localeOf(context).languageCode,
  );
  final calc = KinshipCalculator(data);
  final res = <String, ({String? label, FamilyBranch branch})>{};
  for (final id in ids) {
    if (id == focus) {
      res[id] = (label: l.focusSelf, branch: FamilyBranch.self);
      continue;
    }
    final r = calc.relation(focus, id);
    res[id] = (
      // Long descriptions of distant relatives: keep the first part.
      label: r.type == RelationType.none
          ? null
          : namer.name(r, data).split(' — ').first,
      branch: branchOf(r, data),
    );
  }
  return res;
}

/// Each couple (or single parent) gets its own line colour, so that the
/// children of a man's first and second marriage can be told apart.
const _familyPalette = [
  Color(0xFF2E7D6B),
  Color(0xFFC2185B),
  Color(0xFF1565C0),
  Color(0xFFEF6C00),
  Color(0xFF6A1B9A),
  Color(0xFF00838F),
  Color(0xFF5D4037),
];

class _EdgePainter extends CustomPainter {
  final TreeLayout layout;
  final ColorScheme colors;
  final Color background;
  _EdgePainter(this.layout, this.colors, this.background);

  static const _heartRadius = 13.0;

  /// Centre of the heart drawn between two spouses (if both are shown).
  Offset? _coupleCenter(List<String> parents) {
    if (parents.length < 2) return null;
    final a = layout.rectOf(parents[0]), b = layout.rectOf(parents[1]);
    if ((a.center.dy - b.center.dy).abs() > 1) return null;
    final left = a.left < b.left ? a : b;
    final right = a.left < b.left ? b : a;
    return Offset((left.right + right.left) / 2, left.center.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // ---- parent → children lines, one colour per family
    final familyKeys = <String>[];
    for (final e in layout.familyEdges) {
      final key = ([...e.parents]..sort()).join('|');
      if (!familyKeys.contains(key)) familyKeys.add(key);
    }
    for (final e in layout.familyEdges) {
      final key = ([...e.parents]..sort()).join('|');
      final color =
          _familyPalette[familyKeys.indexOf(key) % _familyPalette.length];
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      final child = layout.rectOf(e.child);
      final parents = e.parents.map(layout.rectOf).toList();
      final couple = _coupleCenter(e.parents);
      final anchor = couple != null
          ? couple.translate(0, _heartRadius)
          : parents.first.bottomCenter;
      final parentBottom = parents.first.bottom;
      final midY = parentBottom + (child.top - parentBottom) / 2;
      final pts = [
        anchor,
        Offset(anchor.dx, midY),
        Offset(child.center.dx, midY),
        child.topCenter,
      ];
      if (e.kind == ParentKind.biological) {
        final path = Path()..moveTo(pts[0].dx, pts[0].dy);
        for (final p in pts.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, paint);
      } else {
        // Dashed for milk (nursing) and adoptive links.
        for (var i = 0; i < pts.length - 1; i++) {
          _dashed(canvas, pts[i], pts[i + 1], paint);
        }
      }
      // Small arrow head into the child card.
      canvas.drawPath(
        Path()
          ..moveTo(child.center.dx - 5, child.top - 7)
          ..lineTo(child.center.dx, child.top - 1)
          ..lineTo(child.center.dx + 5, child.top - 7),
        paint,
      );
    }

    // ---- marriages: a line with a heart in the middle
    final spousePaint = Paint()
      ..color = colors.tertiary
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;
    for (final e in layout.spouseEdges) {
      final ra = layout.rectOf(e.a), rb = layout.rectOf(e.b);
      final left = ra.left < rb.left ? ra : rb;
      final right = ra.left < rb.left ? rb : ra;
      final y = left.center.dy;
      final p1 = Offset(left.right, y), p2 = Offset(right.left, y);
      final married = e.status == UnionStatus.married;
      if (married) {
        canvas.drawLine(p1, p2, spousePaint);
      } else {
        _dashed(canvas, p1, p2, spousePaint);
      }
      final c = Offset((p1.dx + p2.dx) / 2, y);
      canvas.drawCircle(c, _heartRadius, Paint()..color = background);
      canvas.drawCircle(c, _heartRadius, spousePaint);
      final icon = switch (e.status) {
        UnionStatus.married => Icons.favorite,
        UnionStatus.divorced => Icons.heart_broken,
        UnionStatus.widowed => Icons.favorite_border,
      };
      final tp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: 15,
            color: colors.tertiary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p) {
    const dash = 6.0, gap = 4.0;
    final total = (b - a).distance;
    if (total == 0) return;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final end = (d + dash).clamp(0, total).toDouble();
      c.drawLine(a + dir * d, a + dir * end, p);
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _EdgePainter old) =>
      old.layout != layout ||
      old.colors != colors ||
      old.background != background;
}
