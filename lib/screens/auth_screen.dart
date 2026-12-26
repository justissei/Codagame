import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../store/pending_sign_in.dart';
import '../supabase/backend.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/email_code_form.dart';
import '../widgets/password_field.dart';
import '../widgets/unsent_dialog.dart';

/// Signing in with a code by email (first the address, then the code) or with
/// a password. A new account always starts with a code.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.account, this.next});

  final AccountSync account;

  /// The lesson to open afterwards.
  final String? next;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with EmailCodeForm {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

  bool _withPassword = false;

  /// Whether [error] is about the address, not the password under it.
  bool _badAddress = false;

  /// The address waiting for its code; null while asking for the address.
  String? _sentTo;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final pending = await loadPendingSignIn();
    if (pending == null || !mounted || busy || _sentTo != null) return;
    _email.text = pending.email;
    _askForCode(pending.email, resendWait - pending.age);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _askForCode(String email, Duration wait) {
    setState(() {
      _sentTo = email;
      error = null;
    });
    startWait(wait);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _codeFocus.requestFocus(),
    );
  }

  Future<void> _send() async {
    final email = readEmail(_email);
    if (email == null) return;
    await request(() async {
      final first = _sentTo == null;
      // Saved up front: Android may close the app before the answer comes.
      await savePendingSignIn(email);
      try {
        await widget.account.sendCode(email);
      } on BackendException catch (e) {
        if (e.error == BackendError.slow) {
          // The email may well be on its way.
          if (mounted) _askForCode(email, resendWait);
        } else if (first) {
          await clearPendingSignIn();
        }
        rethrow;
      }
      if (mounted) _askForCode(email, resendWait);
    });
  }

  Future<void> _signIn() async {
    final email = readEmail(_email);
    _badAddress = email == null;
    if (email == null) return;
    if (_password.text.isEmpty) {
      return setState(() => error = 'Passwordnya belum diisi');
    }
    await request(() async {
      final signedIn = await widget.account.signInWithPassword(
        email,
        _password.text,
        confirmDiscard: _confirmDiscard,
      );
      if (mounted && signedIn) _leave();
    }, slow: 'Internetnya lambat. Coba lagi');
  }

  Future<bool> _confirmDiscard(String unsent) async =>
      mounted &&
      await confirmDiscardUnsent(context, unsent, confirm: 'Tetap masuk');

  void _switchWay() {
    _password.clear();
    setState(() {
      _withPassword = !_withPassword;
      error = null;
    });
  }

  Future<void> _verify() async {
    final code = readCode(_code);
    if (code == null) return;
    await request(() async {
      final signedIn = await widget.account.verifyCode(
        _sentTo!,
        code,
        confirmDiscard: _confirmDiscard,
      );
      // The code is used up either way.
      await clearPendingSignIn();
      if (!mounted) return;
      signedIn ? _leave() : _changeEmail();
    });
  }

  void _changeEmail() {
    unawaited(clearPendingSignIn());
    _code.clear();
    setState(() {
      _sentTo = null;
      error = null;
    });
  }

  void _leave() {
    final next = widget.next;
    if (next != null &&
        (next.startsWith('/lesson/') || next.startsWith('/exam/'))) {
      context.pushReplacement(next);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  void _close() => context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sentTo = _sentTo;

    return ConfirmLeave(
      active: sentTo != null,
      title: 'Keluar sebelum masuk?',
      message: () =>
          'Kamu belum masuk ke akunmu. Kodenya bisa dipakai kalau kamu balik '
          'ke sini selama masih berlaku.',
      onLeave: _close,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Tutup',
                        onPressed: () async {
                          if (!await Navigator.maybePop(context) && mounted) {
                            _close();
                          }
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                sentTo == null ? 'Masuk' : 'Cek emailmu',
                                style: text.headlineSmall,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              sentTo == null
                                  ? _withPassword
                                        ? 'Belum punya password? Masuk pakai kode '
                                              'dulu, lalu buat di Pengaturan, '
                                              'bagian Akun.'
                                        : 'Biar progresmu ikut ke HP lain. '
                                              'Kodenya dikirim ke emailmu.'
                                  : 'Kodenya dikirim ke $sentTo. Kalau belum '
                                        'kelihatan, cek folder spam.',
                              style: text.bodyMedium,
                            ),
                            const SizedBox(height: 24),
                            if (sentTo == null)
                              TextField(
                                key: const ValueKey('email'),
                                controller: _email,
                                autofocus: true,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: _withPassword
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                autofillHints: const [AutofillHints.email],
                                autocorrect: false,
                                onSubmitted: _withPassword
                                    ? null
                                    : (_) => _send(),
                                decoration: InputDecoration(
                                  labelText: 'Email',
                                  errorText: _withPassword && !_badAddress
                                      ? null
                                      : error,
                                ),
                              )
                            else
                              TextField(
                                key: const ValueKey('code'),
                                controller: _code,
                                focusNode: _codeFocus,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                onSubmitted: (_) => _verify(),
                                decoration: InputDecoration(
                                  labelText: 'Kode dari email',
                                  errorText: error,
                                ),
                              ),
                            if (sentTo == null && _withPassword) ...[
                              const SizedBox(height: 16),
                              PasswordField(
                                controller: _password,
                                label: 'Password',
                                autofillHint: AutofillHints.password,
                                error: _badAddress ? null : error,
                                onSubmitted: _signIn,
                              ),
                            ],
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : sentTo != null
                                  ? _verify
                                  : _withPassword
                                  ? _signIn
                                  : _send,
                              child: Text(switch ((busy, sentTo)) {
                                (true, null) when _withPassword =>
                                  'Sebentar...',
                                (false, null) when _withPassword => 'Masuk',
                                (true, null) => 'Mengirim...',
                                (false, null) => 'Kirim kode',
                                (true, _) => 'Sebentar...',
                                (false, _) => 'Masuk',
                              }),
                            ),
                            if (sentTo == null) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: busy ? null : _switchWay,
                                child: Text(
                                  _withPassword
                                      ? 'Lupa password? Pakai kode'
                                      : 'Pakai password',
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Masuk pakai Google dan lainnya: segera hadir.',
                                style: text.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                            if (sentTo != null) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: busy || wait > 0 ? null : _send,
                                child: Text(
                                  wait > 0
                                      ? 'Kirim ulang ($wait detik lagi)'
                                      : 'Kirim ulang',
                                ),
                              ),
                              TextButton(
                                onPressed: busy ? null : _changeEmail,
                                child: const Text('Ganti email'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
