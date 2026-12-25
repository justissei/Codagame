import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../store/pending_email_change.dart';
import '../supabase/backend.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/email_code_form.dart';
import '../widgets/settings_page.dart';

enum _Step { address, oldCode, newCode }

/// Moving the account to another address: the new address, then the code sent
/// to the old one, then the code sent to the new one.
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key, required this.account});

  final AccountSync account;

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen>
    with EmailCodeForm {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  late final String _from = widget.account.email ?? '';
  _Step _step = _Step.address;
  String _to = '';

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final pending = await loadPendingEmailChange(_from);
    if (pending == null || !mounted || busy || _step != _Step.address) return;
    _email.text = _to = pending.to;
    _askForCode(pending.oldConfirmed ? _Step.newCode : _Step.oldCode);
    startWait(resendWait - pending.age);
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _askForCode(_Step step) {
    _code.clear();
    setState(() {
      _step = step;
      error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _codeFocus.requestFocus(),
    );
  }

  /// Without a live session no code can work; Akun offers to sign in again.
  bool _sessionLost() {
    final lost = !widget.account.signedIn || widget.account.sessionEnded;
    if (lost) context.go('/settings/account');
    return lost;
  }

  Future<void> _send() async {
    // The keyboard can send too, even while the button is off.
    if (wait > 0 || _sessionLost()) return;
    final to = readEmail(_email);
    if (to == null) return;
    if (to == _from) {
      setState(() => error = 'Itu emailmu yang sekarang');
      return;
    }
    await request(() async {
      final first = _step == _Step.address;
      _to = to;
      // Saved up front: Android may close the app before the answer comes.
      await savePendingEmailChange(_from, to);
      try {
        await widget.account.changeEmail(to);
      } on BackendException catch (e) {
        if (e.error == BackendError.tooMany && mounted) startWait(resendWait);
        if (e.error == BackendError.slow) {
          // The emails may well be on their way.
          if (mounted) _codesSent();
        } else if (first) {
          await clearPendingEmailChange();
        } else if (_step == _Step.newCode) {
          await savePendingOldConfirmed();
        }
        rethrow;
      }
      if (!mounted) return;
      // An earlier change went through after all; its answer got lost.
      widget.account.email == to ? await _finish() : _codesSent();
    });
  }

  void _codesSent() {
    _askForCode(_Step.oldCode);
    startWait(resendWait);
  }

  Future<void> _confirm() async {
    // An answer that came after the time limit already finished the change.
    if (widget.account.email == _to) return _finish();
    if (_sessionLost()) return;
    final code = readCode(_code);
    if (code == null) return;
    await request(() async {
      final old = _step == _Step.oldCode;
      await widget.account.confirmEmailChange(old ? _from : _to, code);
      // Only the account knows whether that was the last code: a resend whose
      // answer got lost makes the server ask for both again.
      if (widget.account.email == _to) return _finish();
      old
          ? await savePendingOldConfirmed()
          : await savePendingEmailChange(_from, _to);
      if (mounted) _askForCode(old ? _Step.newCode : _Step.oldCode);
    });
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go('/settings/account');

  Future<void> _finish() async {
    await clearPendingEmailChange();
    if (mounted) _leave();
  }

  void _otherAddress() {
    unawaited(clearPendingEmailChange());
    _code.clear();
    setState(() {
      _step = _Step.address;
      error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final asking = _step == _Step.address;
    return ConfirmLeave(
      active: !asking,
      title: 'Keluar dari ganti email?',
      message: () =>
          'Emailmu belum berganti, masih $_from. Kamu bisa balik ke sini dan '
          'melanjutkan selama kodenya masih berlaku.',
      onLeave: _leave,
      child: SettingsPage(
        title: 'Ganti email',
        children: [
          Semantics(
            liveRegion: true,
            child: Text(switch (_step) {
              _Step.address =>
                'Emailmu sekarang $_from. Kami kirim kode ke email lama dan ke '
                    'email baru. Progresmu tetap ikut.',
              _Step.oldCode =>
                'Langkah 1 dari 2. Buka email lamamu, $_from, lalu ketik kodenya '
                    'di sini. Kalau belum kelihatan, cek folder spam.',
              _Step.newCode =>
                'Langkah 2 dari 2. Sekarang buka email barumu, $_to, dan ketik '
                    'kode yang ada di sana. Kalau belum kelihatan, cek folder '
                    'spam.',
            }, style: text.bodyMedium),
          ),
          const SizedBox(height: 4),
          if (asking)
            TextField(
              key: const ValueKey('email'),
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                labelText: 'Email baru',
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
              onSubmitted: (_) => _confirm(),
              decoration: InputDecoration(
                labelText: _step == _Step.oldCode
                    ? 'Kode dari email lama'
                    : 'Kode dari email baru',
                errorText: error,
              ),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: busy || (asking && wait > 0)
                ? null
                : (asking ? _send : _confirm),
            child: Text(switch ((busy, _step)) {
              (true, _Step.address) => 'Mengirim...',
              (true, _) => 'Sebentar...',
              (false, _Step.address) when wait > 0 =>
                'Kirim kode ($wait detik lagi)',
              (false, _Step.address) => 'Kirim kode',
              (false, _Step.oldCode) => 'Lanjut',
              (false, _Step.newCode) => 'Ganti email',
            }),
          ),
          if (!asking) ...[
            TextButton(
              onPressed: busy || wait > 0 ? null : _send,
              child: Text(
                wait > 0
                    ? 'Kirim ulang dua kode ($wait detik lagi)'
                    : 'Kirim ulang dua kode',
                textAlign: TextAlign.center,
              ),
            ),
            TextButton(
              onPressed: busy ? null : _otherAddress,
              child: const Text('Pakai alamat lain'),
            ),
          ],
        ],
      ),
    );
  }
}
