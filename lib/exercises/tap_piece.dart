import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';

/// A tappable answer piece: a choice, a line of code or a token.
class TapPiece extends StatelessWidget {
  const TapPiece({
    super.key,
    required this.text,
    required this.semanticsLabel,
    required this.onTap,
    this.selected = false,
    this.code = false,
    this.leading,
  });

  final String text;
  final String semanticsLabel;
  final VoidCallback? onTap;
  final bool selected;
  final bool code;

  /// Shown before the text, e.g. a line number; wrapped text stays indented.
  final String? leading;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final body = Theme.of(context).textTheme.bodyMedium!;
    final style = code
        ? body.copyWith(fontFamily: codeFont, fontSize: 14)
        : body;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: selected ? p.action : Colors.transparent,
        width: 2,
      ),
    );
    return Semantics(
      label: semanticsLabel,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: PressScale(
        builder: (context, onPress) => Material(
          color: p.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            onHighlightChanged: onPress,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: leading == null
                    ? Text(text, style: style)
                    : Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Text(leading!, style: style),
                          ),
                          Expanded(child: Text(text, style: style)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
