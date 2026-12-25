import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// A page that closes when its content is pulled down from the top. The page
/// below shows meanwhile.
class PullToClose extends StatefulWidget {
  const PullToClose({super.key, required this.onClose, required this.child});

  final VoidCallback onClose;

  /// Holds one vertical scroll view.
  final Widget child;

  @override
  State<PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<PullToClose> {
  /// How far down counts as closing.
  static const _enough = 110.0;

  double _pulled = 0;
  bool _held = false;
  bool _closing = false;

  void _setPulled(double pulled, {required bool held}) {
    if (_closing) return;
    // Else the page below is not painted.
    if (pulled > 0) ModalRoute.of(context)?.overlayEntries.first.opaque = false;
    setState(() {
      _pulled = pulled;
      _held = held;
    });
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    switch (n) {
      case OverscrollNotification(:final overscroll, dragDetails: _?)
          when overscroll < 0 || _pulled > 0:
        // A page too short to scroll reports the way back up here too.
        _setPulled(max(0, _pulled - overscroll), held: true);
      case ScrollUpdateNotification(:final scrollDelta?, dragDetails: _?)
          when _pulled > 0:
        _setPulled((_pulled - scrollDelta).clamp(0, _pulled), held: true);
      case ScrollEndNotification() when _pulled > _enough:
        _closing = true;
        widget.onClose();
      case ScrollEndNotification() when _pulled > 0:
        _setPulled(0, held: false);
      default:
    }
    return false;
  }

  void _settled() {
    if (_pulled == 0 && !_closing && mounted) {
      final route = ModalRoute.of(context);
      if (route?.animation?.isCompleted ?? false) {
        route!.overlayEntries.first.opaque = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: AnimatedContainer(
          duration: _held ? Duration.zero : motion(context),
          curve: settle,
          onEnd: _settled,
          transform: Matrix4.translationValues(0, _pulled, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(_pulled > 0 ? 20 : 0),
            ),
          ),
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(overscroll: false),
            child: widget.child,
          ),
        ),
      );
}
