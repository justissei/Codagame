import 'package:material_ui/material_ui.dart';

import 'confirm.dart' as dialog;

/// Asks before lessons that never reached the account are removed from this
/// device. [confirm] names what happens next.
Future<bool> confirmDiscardUnsent(
  BuildContext context,
  int unsent, {
  required String confirm,
}) => dialog.confirm(
  context,
  title: 'Ada yang belum terkirim',
  message:
      '$unsent pelajaran yang selesai di perangkat ini belum tersimpan di '
      'akunnya. Kalau lanjut, catatannya hilang.',
  yes: confirm,
);
