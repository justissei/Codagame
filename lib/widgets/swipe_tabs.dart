import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// Screens side by side: swipe between them, or let another [index], from a tap
/// on their menu, slide there.
class SwipeTabs extends StatefulWidget {
  const SwipeTabs({
    super.key,
    required this.index,
    this.onSwipe,
    required this.children,
  });

  final int index;

  /// Null for tabs that only slide, and leave a swipe to those around them.
  final ValueChanged<int>? onSwipe;
  final List<Widget> children;

  @override
  State<SwipeTabs> createState() => _SwipeTabsState();
}

class _SwipeTabsState extends State<SwipeTabs> {
  late final _pages = PageController(initialPage: widget.index);

  /// Slides started by a nav tap and still running; tabs passed on the way do
  /// not count. A second tap starts one before the first has ended.
  int _slides = 0;

  @override
  void didUpdateWidget(SwipeTabs old) {
    super.didUpdateWidget(old);
    final index = widget.index;
    if (index != old.index && index != _pages.page?.round()) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _slideTo(index));
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _slideTo(int index) async {
    if (!mounted) return;
    _slides++;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      await _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: settle,
      );
    }
    _slides--;
  }

  bool _onScreen(int index) {
    final ready = _pages.hasClients && _pages.position.hasContentDimensions;
    final page = ready ? _pages.page! : widget.index;
    return (page - index).abs() < 0.99;
  }

  void _select(int index) {
    if (index != widget.index) widget.onSwipe?.call(index);
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollEndNotification>(
        // A finger can catch the slide midway; settle on the page it left.
        onNotification: (n) {
          if (n.depth == 0) _select(_pages.page!.round());
          return false;
        },
        child: PageView(
          controller: _pages,
          physics: widget.onSwipe == null
              ? const NeverScrollableScrollPhysics()
              : null,
          // Every tab is laid out with the first one: doing it on the first
          // visit drops frames in the middle of the slide.
          allowImplicitScrolling: true,
          scrollCacheExtent: ScrollCacheExtent.viewport(
            widget.children.length.toDouble(),
          ),
          onPageChanged: (index) {
            if (_slides == 0) _select(index);
          },
          children: [
            for (final (i, child) in widget.children.indexed)
              AnimatedBuilder(
                animation: _pages,
                // Unseen, a tab stays silent and keeps its entrance for later.
                builder: (_, child) => ExcludeSemantics(
                  excluding: !_onScreen(i),
                  child: TickerMode(enabled: _onScreen(i), child: child!),
                ),
                child: child,
              ),
          ],
        ),
      );
}
