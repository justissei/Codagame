import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// The top-level screens side by side: swipe between them, or let a tap on
/// the bottom navigation slide there.
class SwipeTabs extends StatefulWidget {
  const SwipeTabs({super.key, required this.shell, required this.children});

  final StatefulNavigationShell shell;
  final List<Widget> children;

  @override
  State<SwipeTabs> createState() => _SwipeTabsState();
}

class _SwipeTabsState extends State<SwipeTabs> {
  late final _pages = PageController(initialPage: widget.shell.currentIndex);

  /// Slides started by a nav tap and still running; tabs passed on the way do
  /// not count. A second tap starts one before the first has ended.
  int _slides = 0;

  @override
  void didUpdateWidget(SwipeTabs old) {
    super.didUpdateWidget(old);
    final index = widget.shell.currentIndex;
    if (index != old.shell.currentIndex && index != _pages.page?.round()) {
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
    final page = ready ? _pages.page! : widget.shell.currentIndex;
    return (page - index).abs() < 0.99;
  }

  void _select(int index) {
    if (index != widget.shell.currentIndex) widget.shell.goBranch(index);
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
