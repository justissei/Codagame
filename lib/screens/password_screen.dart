import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/email_code_form.dart';
import '../widgets/password_field.dart';
import '../widgets/settings_page.dart';

/// Sets the account's password, for signing in without waiting for a code.
class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key, required this.account});

  final AccountSync account;

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> with EmailCodeForm {
  final _password = TextEditingController();
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go('/settings/account');

  Future<void> _save() async {
    if (!widget.account.signedIn || widget.account.sessionEnded) {
      return context.go('/settings/account');
    }
    final password = _password.text;
    // The server reads no more than 72 bytes.
    final problem = password.length < 8
        ? 'Passwordnya minimal 8 karakter'
        : utf8.encode(password).length > 72
        ? 'Passwordnya kepanjangan'
        : null;
    if (problem != null) return setState(() => error = problem);
    await request(() async {
      await widget.account.setPassword(password);
      TextInput.finishAutofillContext();
      if (mounted) setState(() => _saved = true);
    }, slow: 'Internetnya lambat. Coba simpan sekali lagi');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConfirmLeave(
      active: !_saved && _password.text.isNotEmpty,
      title: 'Keluar tanpa menyimpan?',
      message: () => 'Password yang kamu ketik belum disimpan dan akan hilang.',
      onLeave: _leave,
      child: SettingsPage(
        title: 'Password',
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              _saved
                  ? 'Password tersimpan. Lain kali kamu bisa masuk pakai '
                        'password atau kode dari email.'
                  : 'Dengan password, kamu bisa masuk tanpa menunggu kode dari '
                        'email. Kalau sudah punya, password lamamu diganti.',
              style: text.bodyMedium,
            ),
          ),
          const SizedBox(height: 4),
          if (_saved)
            FilledButton(onPressed: _leave, child: const Text('Balik ke Akun'))
          else ...[
            PasswordField(
              controller: _password,
              label: 'Password baru',
              autofillHint: AutofillHints.newPassword,
              autofocus: true,
              helper: 'Minimal 8 karakter',
              error: error,
              onSubmitted: _save,
            ),
            const SizedBox(height: 4),
            FilledButton(
              onPressed: busy ? null : _save,
              child: Text(busy ? 'Menyimpan...' : 'Simpan password'),
            ),
          ],
        ],
      ),
    );
  }
}
