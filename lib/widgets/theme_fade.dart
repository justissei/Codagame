import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';

import '../store/app_theme_store.dart';
import '../theme/motion.dart';

/// Fades a picture of the old colours out over the new ones. Only the picture
/// moves, so the screens are built once for a new theme.
class ThemeFade extends StatefulWidget {
  const ThemeFade({super.key, required this.theme, required this.child});

  final AppTheme theme;
  final Widget child;

  @override
  State<ThemeFade> createState() => _ThemeFadeState();
}

class _ThemeFadeState extends State<ThemeFade>
    with SingleTickerProviderStateMixin {
  final _screen = GlobalKey();
  late final _fade = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status.isCompleted) setState(_drop);
    });
  late final _left = _fade.drive(
    Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: settle)),
  );
  ui.Image? _old;

  @override
  void initState() {
    super.initState();
    widget.theme.addListener(_start);
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final screen =
        _screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    setState(() {
      _drop();
      _old = screen.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    });
    _fade
      ..duration = motion(context)
      ..forward(from: 0);
  }

  void _drop() {
    _old?.dispose();
    _old = null;
  }

  @override
  void dispose() {
    widget.theme.removeListener(_start);
    _fade.dispose();
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(key: _screen, child: widget.child),
      if (_old case final old?)
        IgnorePointer(
          child: RawImage(image: old, fit: BoxFit.fill, opacity: _left),
        ),
    ],
  );
}
