import 'package:material_ui/material_ui.dart';

/// Asks a yes or no question in a dialog that pops in. Dismissing it is a no.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String no = 'Batal',
  required String yes,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) => Transform.scale(
          key: const ValueKey('confirm-pop'),
          scale: scale,
          child: child,
        ),
        child: AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(no),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(yes),
            ),
          ],
        ),
      ),
    ) ??
    false;
