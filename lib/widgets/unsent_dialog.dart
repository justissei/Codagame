import 'package:material_ui/material_ui.dart';

import 'confirm.dart' as dialog;

/// Asks before the [unsent] work, which never reached the account, is removed
/// from this device. [confirm] names what happens next.
Future<bool> confirmDiscardUnsent(
  BuildContext context,
  String unsent, {
  required String confirm,
}) => dialog.confirm(
  context,
  title: 'Ada yang belum terkirim',
  message:
      '$unsent di perangkat ini belum tersimpan di akunnya. Kalau lanjut, '
      'catatannya hilang.',
  yes: confirm,
);
