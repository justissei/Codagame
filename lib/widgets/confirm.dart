import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// Asks a yes or no question in a dialog, under a [picture] if there is one. Dismissing it is a no.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String no = 'Batal',
  required String yes,
  Widget? picture,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => GrowFromTap(
        child: AlertDialog(
          scrollable: true,
          icon: picture,
          title: Text(title),
          content: Text(
            message,
            // The title is centred under a picture.
            textAlign: picture == null ? null : TextAlign.center,
          ),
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
