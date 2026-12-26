import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';

/// A panel that slides up from the bottom, no wider than the screens.
Future<void> showAppSheet(
  BuildContext context, {
  required WidgetBuilder builder,
  bool enableDrag = true,
}) => showModalBottomSheet<void>(
  context: context,
  // Over the bottom navigation too, or a tab could be opened behind it.
  useRootNavigator: true,
  isScrollControlled: true,
  enableDrag: enableDrag,
  useSafeArea: true,
  backgroundColor: Theme.of(context).extension<Palette>()!.surface,
  elevation: 0,
  sheetAnimationStyle: AnimationStyle(
    duration: motion(context),
    reverseDuration: motion(context, 200),
    curve: settle,
  ),
  constraints: const BoxConstraints(maxWidth: 720),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: builder,
);

/// The sheet's title with its close button.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key, this.liveRegion = false});

  final String title;
  final bool liveRegion;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          liveRegion: liveRegion,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Tutup',
        onPressed: () => Navigator.maybePop(context),
      ),
    ],
  );
}
