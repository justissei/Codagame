import 'package:material_ui/material_ui.dart';

/// Asks before lessons that never reached the account are removed from this
/// device. [confirm] names what happens next.
Future<bool> confirmDiscardUnsent(
  BuildContext context,
  int unsent, {
  required String confirm,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Ada yang belum terkirim'),
        content: Text(
          '$unsent pelajaran yang selesai di perangkat ini belum tersimpan di '
          'akunnya. Kalau lanjut, catatannya hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;
