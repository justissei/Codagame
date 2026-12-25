import 'package:material_ui/material_ui.dart';

import 'confirm.dart';

/// Asks before leaving the screen or sheet around [child] while [active], and
/// says in [message] what that does. A close button has to call
/// `Navigator.maybePop` to be asked too.
class ConfirmLeave extends StatelessWidget {
  const ConfirmLeave({
    super.key,
    this.active = true,
    required this.title,
    required this.message,
    this.stay = 'Batal',
    this.leave = 'Keluar',
    required this.onLeave,
    required this.child,
  });

  final bool active;
  final String title;

  /// Worked out when asked, so that it is never out of date.
  final String Function() message;
  final String stay;
  final String leave;
  final VoidCallback onLeave;
  final Widget child;

  Future<void> _ask(BuildContext context) async {
    final sure = await confirm(
      context,
      title: title,
      message: message(),
      no: stay,
      yes: leave,
    );
    if (context.mounted && sure) onLeave();
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !active,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _ask(context);
    },
    child: child,
  );
}
