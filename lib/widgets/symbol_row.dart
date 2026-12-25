import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import 'markdown_text.dart';
import 'side_scroll.dart';

const _symbols = {
  '<': 'kurang dari',
  '>': 'lebih dari',
  '/': 'garis miring',
  '{': 'kurung kurawal buka',
  '}': 'kurung kurawal tutup',
  '(': 'kurung buka',
  ')': 'kurung tutup',
  ';': 'titik koma',
  '=': 'sama dengan',
  '"': 'kutip dua',
  "'": 'kutip satu',
  ':': 'titik dua',
};

/// Puts [s] at the cursor, over any selected text.
void insertAtCursor(TextEditingController c, String s) {
  final text = c.text;
  final at = c.selection.isValid
      ? c.selection
      : TextSelection.collapsed(offset: text.length);
  // A fresh value also ends the keyboard's half-typed word.
  final value = TextEditingValue(
    text: text.replaceRange(at.start, at.end, s),
    selection: TextSelection.collapsed(offset: at.start + s.length),
  );
  final field = FocusManager.instance.primaryFocus?.context
      ?.findAncestorStateOfType<EditableTextState>();
  if (field != null && field.widget.controller == c) {
    // The menu over a selected word would stay on top of the new code.
    field.hideToolbar();
    // Counts as typing, so the field also scrolls to the cursor.
    field.userUpdateTextEditingValue(value, SelectionChangedCause.keyboard);
  } else {
    c.value = value;
  }
}

/// Symbols that take several taps on a phone keyboard.
class SymbolRow extends StatelessWidget {
  const SymbolRow({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return TextFieldTapRegion(
      child: Material(
        color: p.tileEmpty,
        child: SideScroll(
          color: p.tileEmpty,
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              for (final MapEntry(key: symbol, value: name) in _symbols.entries)
                Semantics(
                  label: name,
                  button: true,
                  excludeSemantics: true,
                  onTap: () => insertAtCursor(controller, symbol),
                  child: InkWell(
                    canRequestFocus: false,
                    onTap: () => insertAtCursor(controller, symbol),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Text(
                          symbol,
                          style: codeStyle(p).copyWith(fontSize: 18),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
