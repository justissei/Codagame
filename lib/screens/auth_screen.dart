import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../store/pending_sign_in.dart';
import '../supabase/backend.dart';
import '../widgets/unsent_dialog.dart';

const _resendWait = Duration(seconds: 60);
final _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Signing in with a code by email: first the address, then the code.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.account, this.next});

  final AccountSync account;

  /// The lesson to open afterwards.
  final String? next;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

  /// The address waiting for its code; null while asking for the address.
  String? _sentTo;
  String? _error;
  bool _busy = false;
  int _wait = 0; // Seconds until another code may be asked for.
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final pending = await loadPendingSignIn();
    if (pending == null || !mounted || _busy || _sentTo != null) return;
    _email.text = pending.email;
    _askForCode(pending.email, _resendWait - pending.age);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _askForCode(String email, Duration wait) {
    _timer?.cancel();
    setState(() {
      _sentTo = email;
      _error = null;
      _wait = wait.isNegative ? 0 : wait.inSeconds;
    });
    if (_wait > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _wait--);
        if (_wait <= 0) timer.cancel();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _codeFocus.requestFocus(),
    );
  }

  /// Runs one request at a time and shows what went wrong under the field.
  Future<void> _request(Future<void> Function() request) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await request();
    } on BackendException catch (e) {
      debugPrint('Sign in: $e');
      error = switch (e.error) {
        BackendError.offline => 'Nggak ada internet. Coba lagi nanti',
        BackendError.slow =>
          'Internetnya lambat. Kalau kodenya sudah ada, coba lagi',
        BackendError.wrongCode => 'Kodenya salah atau sudah kedaluwarsa',
        BackendError.badEmail => 'Emailnya nggak bisa dipakai. Cek lagi ya',
        BackendError.tooMany => 'Terlalu sering minta kode. Tunggu sebentar ya',
        BackendError.other => 'Ada yang salah. Coba lagi',
      };
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _send() async {
    final email = _email.text.trim().toLowerCase();
    if (!_emailShape.hasMatch(email)) {
      setState(() => _error = 'Emailnya belum lengkap');
      return;
    }
    await _request(() async {
      final first = _sentTo == null;
      // Saved up front: Android may close the app before the answer comes.
      await savePendingSignIn(email);
      try {
        await widget.account.sendCode(email);
      } on BackendException catch (e) {
        if (e.error == BackendError.slow) {
          // The email may well be on its way.
          if (mounted) _askForCode(email, _resendWait);
        } else if (first) {
          await clearPendingSignIn();
        }
        rethrow;
      }
      if (mounted) _askForCode(email, _resendWait);
    });
  }

  Future<void> _verify() async {
    final code = _code.text.replaceAll(RegExp(r'\D'), '');
    if (code.length < 6 || code.length > 10) {
      setState(() => _error = 'Kodenya belum lengkap');
      return;
    }
    await _request(() async {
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
    _timer?.cancel();
    _code.clear();
    setState(() {
      _sentTo = null;
      _error = null;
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
                              ? 'Biar progresmu ikut ke HP dan komputer. '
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
                              errorText: _error,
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
                              errorText: _error,
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _busy
                              ? null
                              : (sentTo == null ? _send : _verify),
                          child: Text(switch ((_busy, sentTo)) {
                            (true, null) => 'Mengirim...',
                            (false, null) => 'Kirim kode',
                            (true, _) => 'Sebentar...',
                            (false, _) => 'Masuk',
                          }),
                        ),
                        if (sentTo != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _busy || _wait > 0 ? null : _send,
                            child: Text(
                              _wait > 0
                                  ? 'Kirim ulang ($_wait detik lagi)'
                                  : 'Kirim ulang',
                            ),
                          ),
                          TextButton(
                            onPressed: _busy ? null : _changeEmail,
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
