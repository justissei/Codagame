import 'package:material_ui/material_ui.dart';

/// A password that can be shown while typing; typos are common on a phone.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.autofillHint,
    this.onSubmitted,
    this.autofocus = false,
    this.action = TextInputAction.done,
    this.helper,
    this.error,
  });

  final TextEditingController controller;
  final String label;

  /// One of [AutofillHints]: a password to fill in, or a new one to save.
  final String autofillHint;

  /// Null to only move on to the next field.
  final VoidCallback? onSubmitted;
  final bool autofocus;
  final TextInputAction action;
  final String? helper;
  final String? error;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    autofocus: widget.autofocus,
    obscureText: _hidden,
    enableSuggestions: false,
    autocorrect: false,
    keyboardType: TextInputType.visiblePassword,
    textInputAction: widget.action,
    autofillHints: [widget.autofillHint],
    onSubmitted: (_) => widget.onSubmitted?.call(),
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      errorText: widget.error,
      suffixIcon: IconButton(
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        tooltip: _hidden ? 'Lihat password' : 'Sembunyikan password',
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
  );
}
