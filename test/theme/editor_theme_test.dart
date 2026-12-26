import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/editor_look.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/editor_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/code_editor.dart';
import 'package:material_ui/material_ui.dart';

import '../support/contrast.dart';

void main() {
  for (final reward in EditorLook.values) {
    testWidgets('${reward.themeName}: the accent colours the cursor and the '
        'selection, and selected code stays readable', (tester) async {
      final controller = TextEditingController(text: '<h1>');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      final base = buildTheme(Palette.light, Brightness.light);
      await tester.pumpWidget(
        MaterialApp(
          theme: base,
          home: Scaffold(
            body: Theme(
              data: editorTheme(base, reward),
              child: CodeEditor(
                controller: controller,
                focusNode: focus,
                readOnly: false,
              ),
            ),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.cursorColor, reward.accent);
      final selection = field.selectionColor!;
      expect(selection.withValues(alpha: 1), reward.accent);
      expect(
        contrast(reward.ink, Color.alphaBlend(selection, reward.surface)),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
