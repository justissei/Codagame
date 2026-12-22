import 'package:material_ui/material_ui.dart';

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
  });

  final String text;
  final String semanticsLabel;
  final VoidCallback? onTap;
  final bool selected;
  final bool code;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final body = Theme.of(context).textTheme.bodyMedium!;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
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
      child: Material(
        color: p.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Text(
                text,
                style: code
                    ? body.copyWith(fontFamily: 'monospace', fontSize: 14)
                    : body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
