import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import 'markdown_text.dart';
import 'side_scroll.dart';
import 'symbol_row.dart';

/// Plain code field with line numbers; long lines scroll instead of wrapping.
class CodeEditor extends StatelessWidget {
  const CodeEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.readOnly,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool readOnly;

  static final _padding = SideScroll.codePadding.copyWith(left: 4);

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Taps beside the field: the line numbers and the empty edge.
  void _open() {
    focusNode.requestFocus();
    // A focused field whose keyboard was closed does not reopen it by itself.
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final style = codeStyle(p).copyWith(height: 1.5);
    // The same strut on both sides keeps each number beside its line.
    final strut = StrutStyle.fromTextStyle(style, forceStrutHeight: true);

    final field = Semantics(
      label: 'Editor kode',
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        readOnly: readOnly,
        style: style,
        strutStyle: strut,
        decoration: null,
        maxLines: null,
        minLines: 8,
        // On Android a web address is the only kind of field that keyboards
        // leave uncorrected and that is not taken for a password, which opens
        // a separate "safe keyboard" on some phones. It has no Enter of its own.
        keyboardType: _android ? TextInputType.url : TextInputType.multiline,
        textInputAction: _android ? TextInputAction.unspecified : null,
        onEditingComplete: _android
            ? () => insertAtCursor(controller, '\n')
            : null,
        inputFormatters: const [_KeepDoubleSpace()],
        autocorrect: false,
        enableSuggestions: _android,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        // Keeps the cursor clear of the fade on the right.
        scrollPadding: const EdgeInsets.all(40),
      ),
    );

    // Part of the field, or the tap would first take the focus away.
    return TextFieldTapRegion(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: readOnly ? null : _open,
        child: ListenableBuilder(
          listenable: focusNode,
          builder: (context, child) => Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: focusNode.hasFocus
                  ? Border.all(color: p.action, width: 2)
                  : null,
            ),
            child: child,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                // The gap on the right stays when the code scrolls.
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 0),
                child: ExcludeSemantics(
                  child: ValueListenableBuilder(
                    valueListenable: controller,
                    builder: (context, value, _) => Text(
                      [
                        for (
                          var i = 1;
                          i <= '\n'.allMatches(value.text).length + 1;
                          i++
                        )
                          '$i',
                      ].join('\n'),
                      textAlign: TextAlign.right,
                      style: style.copyWith(color: p.inkMuted),
                      strutStyle: strut,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SideScroll(
                    padding: _padding,
                    color: p.surface,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: box.maxWidth - _padding.horizontal,
                      ),
                      child: IntrinsicWidth(child: field),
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

/// Phone keyboards turn two spaces into ". ", which breaks indentation.
class _KeepDoubleSpace extends TextInputFormatter {
  const _KeepDoubleSpace();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final at = oldValue.selection.end;
    final old = oldValue.text;
    if (!oldValue.selection.isCollapsed || at < 1 || old[at - 1] != ' ') {
      return newValue;
    }
    final before = old.substring(0, at - 1), after = old.substring(at);
    return newValue.text == '$before. $after'
        ? TextEditingValue(
            text: '$before  $after',
            selection: TextSelection.collapsed(offset: at + 1),
          )
        : newValue;
  }
}
