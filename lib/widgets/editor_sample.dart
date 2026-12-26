import 'package:material_ui/material_ui.dart';

import '../logic/editor_look.dart';
import '../theme/editor_theme.dart';
import '../theme/palette.dart';
import 'markdown_text.dart';

/// A scrap of code in an editor theme's colours. Says nothing to a screen
/// reader; the theme's name stands beside it.
class EditorSample extends StatelessWidget {
  const EditorSample(this.code, {super.key, required this.look});

  final String code;

  /// Null for the standard editor.
  final EditorLook? look;

  @override
  Widget build(BuildContext context) {
    final p = editorTheme(Theme.of(context), look).extension<Palette>()!;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface,
          // The standard editor has the colour of the panel around it.
          border: Border.all(color: p.inkMuted),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(code, style: codeStyle(p).copyWith(height: 1.5)),
      ),
    );
  }
}
