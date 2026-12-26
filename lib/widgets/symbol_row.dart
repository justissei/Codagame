import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';
import 'markdown_text.dart';
import 'side_scroll.dart';

const _names = {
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

/// What each language needs most comes first: a 360 dp phone shows about seven
/// keys before scrolling.
const _order = {
  'html': '<>/="\':;(){}',
  'css': '{}:;()"\'/><=',
  'js': '(){};="\':<>/',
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
  const SymbolRow({
    super.key,
    required this.controller,
    required this.language,
  });

  final TextEditingController controller;

  /// html, css or js.
  final String language;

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
              for (final symbol in _order[language]!.split(''))
                Semantics(
                  label: _names[symbol],
                  button: true,
                  excludeSemantics: true,
                  onTap: () => insertAtCursor(controller, symbol),
                  child: Pressable(
                    scale: Pressable.small,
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
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whether the phone's keyboard is open for the code with this [focus].
/// Android keeps the focus after its keyboard is closed, so focus alone would
/// hide the button below the code for good.
bool isTyping(BuildContext context, FocusNode focus) =>
    focus.hasFocus &&
    MediaQuery.viewInsetsOf(context).bottom > 0 &&
    switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
