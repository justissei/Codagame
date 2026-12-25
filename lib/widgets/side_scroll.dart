import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// Scrolls sideways. The visible bar and the fade to [color] tell beginners
/// that more is hidden on the right.
class SideScroll extends StatefulWidget {
  const SideScroll({
    super.key,
    required this.color,
    required this.child,
    this.padding = codePadding,
  });

  /// The field behind [child].
  final Color color;
  final Widget child;

  final EdgeInsets padding;

  static const codePadding = EdgeInsets.fromLTRB(12, 12, 12, 18);

  @override
  State<SideScroll> createState() => _SideScrollState();
}

class _SideScrollState extends State<SideScroll> {
  final _scroll = ScrollController();

  /// True while code is hidden past the right edge.
  bool _more = false;

  bool _track(ScrollMetrics m) {
    // A text field inside has its own vertical scrolling.
    if (m.axis != Axis.horizontal) return false;
    final more = m.extentAfter > 0.5;
    if (more != _more) setState(() => _more = more);
    return false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _track(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _track(n.metrics),
          child: RawScrollbar(
            controller: _scroll,
            thumbVisibility: true,
            // On a phone a finger drags the content; a bar that takes taps
            // would steal them from the symbols above it.
            interactive: switch (Theme.of(context).platform) {
              TargetPlatform.android || TargetPlatform.iOS => false,
              _ => true,
            },
            thumbColor: Theme.of(context).extension<Palette>()!.inkMuted,
            thickness: 4,
            radius: const Radius.circular(4),
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
      if (_more)
        Positioned(
          key: const ValueKey('code-more-fade'),
          top: 0,
          right: 0,
          bottom: 0,
          width: 40,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [widget.color.withValues(alpha: 0), widget.color],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
