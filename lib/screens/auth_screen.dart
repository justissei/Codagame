import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../store/pending_sign_in.dart';
import '../supabase/backend.dart';
import '../widgets/email_code_form.dart';
import '../widgets/unsent_dialog.dart';

/// Signing in with a code by email: first the address, then the code.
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
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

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

  Future<void> _verify() async {
    final code = readCode(_code);
    if (code == null) return;
    await request(() async {
      final signedIn = await widget.account.verifyCode(
        _sentTo!,
        code,
        confirmDiscard: (unsent) async =>
            mounted &&
            await confirmDiscardUnsent(context, unsent, confirm: 'Tetap masuk'),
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
    if (next != null && next.startsWith('/lesson/')) {
      context.pushReplacement(next);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sentTo = _sentTo;

    return Scaffold(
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
                      onPressed: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                              ? 'Biar progresmu ikut ke HP lain. '
                                    'Nggak perlu password, kodenya dikirim ke '
                                    'emailmu.'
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
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            onSubmitted: (_) => _send(),
                            decoration: InputDecoration(
                              labelText: 'Email',
                              errorText: error,
                            ),
                          )
                        else
                          TextField(
                            key: const ValueKey('code'),
                            controller: _code,
                            focusNode: _codeFocus,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            onSubmitted: (_) => _verify(),
                            decoration: InputDecoration(
                              labelText: 'Kode dari email',
                              errorText: error,
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: busy
                              ? null
                              : (sentTo == null ? _send : _verify),
                          child: Text(switch ((busy, sentTo)) {
                            (true, null) => 'Mengirim...',
                            (false, null) => 'Kirim kode',
                            (true, _) => 'Sebentar...',
                            (false, _) => 'Masuk',
                          }),
                        ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
