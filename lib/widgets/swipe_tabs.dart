import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

  /// A nav tap is sliding the pages, so tabs passed on the way do not count.
  bool _sliding = false;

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
    _sliding = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      await _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
    _sliding = false;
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
          onPageChanged: (index) {
            if (!_sliding) _select(index);
          },
          children: widget.children,
        ),
      );
}
