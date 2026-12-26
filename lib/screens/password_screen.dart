import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../supabase/backend.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/email_code_form.dart';
import '../widgets/password_field.dart';
import '../widgets/settings_page.dart';

enum _Step { password, code, saved }

/// Sets the account's password, for signing in without waiting for a code: the
/// password twice, then a code from the account's email.
class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key, required this.account});

  final AccountSync account;

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> with EmailCodeForm {
  final _password = TextEditingController();
  final _again = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  late final bool _had = widget.account.hasPassword;
  late final String _email = widget.account.email ?? '';
  _Step _step = _Step.password;

  /// The code works once, so after it a refused password needs no new one.
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
    _again.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go('/settings/account');

  /// Without a live session no code can work; Akun offers to sign in again.
  bool _sessionLost() {
    final lost = !widget.account.signedIn || widget.account.sessionEnded;
    if (lost) context.go('/settings/account');
    return lost;
  }

  Future<void> _next() async {
    if (_sessionLost()) return;
    final password = _password.text;
    // The server reads no more than 72 bytes.
    final problem = password.length < 8
        ? 'Passwordnya minimal 8 karakter'
        : utf8.encode(password).length > 72
        ? 'Passwordnya kepanjangan'
        : password != _again.text
        ? 'Kedua password belum sama'
        : null;
    if (problem != null) return setState(() => error = problem);
    if (_confirmed) return request(_store, slow: _slow);
    // Back from the code step, the last code still works.
    if (wait > 0) return _askForCode();
    await _send();
  }

  Future<void> _send() async {
    // The keyboard can send too, even while the button is off.
    if (wait > 0 || _sessionLost()) return;
    await request(() async {
      try {
        await widget.account.sendCode(_email);
      } on BackendException catch (e) {
        // The email may well be on its way.
        if (e.error == BackendError.slow && mounted) _codeSent();
        rethrow;
      }
      if (mounted) _codeSent();
    });
  }

  void _codeSent() {
    startWait(resendWait);
    _askForCode();
  }

  void _askForCode() {
    _code.clear();
    setState(() {
      _step = _Step.code;
      error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _codeFocus.requestFocus(),
    );
  }

  static const _slow = 'Internetnya lambat. Coba simpan sekali lagi';

  Future<void> _save() async {
    if (_sessionLost()) return;
    final code = _confirmed ? '' : readCode(_code);
    if (code == null) return;
    await request(() async {
      if (!_confirmed) {
        await widget.account.confirmCode(code);
        _confirmed = true;
      }
      await _store();
    }, slow: _slow);
  }

  Future<void> _store() async {
    try {
      await widget.account.setPassword(_password.text);
    } on BackendException catch (e) {
      if (e.error == BackendError.weakPassword && mounted) _otherPassword();
      rethrow;
    }
    TextInput.finishAutofillContext();
    if (mounted) setState(() => _step = _Step.saved);
  }

  void _otherPassword() => setState(() {
    _step = _Step.password;
    error = null;
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConfirmLeave(
      active:
          _step == _Step.code ||
          _step == _Step.password &&
              (_password.text.isNotEmpty || _again.text.isNotEmpty),
      title: 'Keluar tanpa menyimpan?',
      message: () => 'Password yang kamu ketik belum disimpan dan akan hilang.',
      onLeave: _leave,
      child: SettingsPage(
        title: _had ? 'Ganti password' : 'Atur password',
        children: [
          Semantics(
            liveRegion: true,
            child: Text(switch (_step) {
              _Step.password =>
                'Dengan password, kamu bisa masuk tanpa menunggu kode dari '
                    'email. Sebelum disimpan, kami kirim kode ke $_email untuk '
                    'memastikan ini kamu.',
              _Step.code =>
                'Buka email $_email, lalu ketik kodenya di sini. Kalau belum '
                    'kelihatan, cek folder spam.',
              _Step.saved =>
                'Password tersimpan. Lain kali kamu bisa masuk pakai password '
                    'atau kode dari email.',
            }, style: text.bodyMedium),
          ),
          const SizedBox(height: 4),
          ...switch (_step) {
            _Step.password => [
              PasswordField(
                key: const ValueKey('password'),
                controller: _password,
                label: 'Password baru',
                autofillHint: AutofillHints.newPassword,
                autofocus: true,
                action: TextInputAction.next,
                helper: 'Minimal 8 karakter',
              ),
              PasswordField(
                key: const ValueKey('again'),
                controller: _again,
                label: 'Ketik sekali lagi',
                autofillHint: AutofillHints.newPassword,
                error: error,
                onSubmitted: _next,
              ),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: busy ? null : _next,
                child: Text(
                  busy
                      ? 'Sebentar...'
                      : _confirmed
                      ? 'Simpan password'
                      : 'Lanjut',
                ),
              ),
            ],
            _Step.code => [
              TextField(
                key: const ValueKey('code'),
                controller: _code,
                focusNode: _codeFocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: 'Kode dari email',
                  errorText: error,
                ),
              ),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: busy ? null : _save,
                child: Text(busy ? 'Menyimpan...' : 'Simpan password'),
              ),
              TextButton(
                onPressed: busy || wait > 0 || _confirmed ? null : _send,
                child: Text(
                  wait > 0
                      ? 'Kirim ulang kode ($wait detik lagi)'
                      : 'Kirim ulang kode',
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                onPressed: busy ? null : _otherPassword,
                child: const Text('Ubah passwordnya'),
              ),
            ],
            _Step.saved => [
              FilledButton(
                onPressed: _leave,
                child: const Text('Balik ke Akun'),
              ),
            ],
          },
        ],
      ),
    );
  }
}
