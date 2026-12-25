import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../supabase/backend.dart';

const resendWait = Duration(seconds: 60);
final _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// What the screens that sign in or change the account share: one request at a
/// time, what went wrong, and the wait before another code.
mixin EmailCodeForm<T extends StatefulWidget> on State<T> {
  String? error;
  bool busy = false;
  int wait = 0; // Seconds until another code may be asked for.
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// The tidied address, or null after saying that it is incomplete.
  String? readEmail(TextEditingController field) {
    final email = field.text.trim().toLowerCase();
    if (_emailShape.hasMatch(email)) return email;
    setState(() => error = 'Emailnya belum lengkap');
    return null;
  }

  /// The digits of the code, or null after saying that some are missing.
  String? readCode(TextEditingController field) {
    final code = field.text.replaceAll(RegExp(r'\D'), '');
    if (code.length >= 6 && code.length <= 10) return code;
    setState(() => error = 'Kodenya belum lengkap');
    return null;
  }

  void startWait(Duration left) {
    _timer?.cancel();
    setState(() => wait = left.isNegative ? 0 : left.inSeconds);
    if (wait == 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => wait--);
      if (wait <= 0) timer.cancel();
    });
  }

  /// Runs one request at a time and keeps what went wrong for the field.
  Future<void> request(
    Future<void> Function() send, {
    String slow = 'Internetnya lambat. Kalau kodenya sudah ada, coba lagi',
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    String? problem;
    try {
      await send();
    } on BackendException catch (e) {
      debugPrint('Account: $e');
      problem = switch (e.error) {
        BackendError.offline => 'Nggak ada internet. Coba lagi nanti',
        BackendError.slow => slow,
        BackendError.wrongCode => 'Kodenya salah atau sudah kedaluwarsa',
        BackendError.wrongPassword =>
          'Email atau passwordnya salah. Belum punya password? Pakai kode',
        BackendError.weakPassword =>
          'Password itu gampang ditebak. Coba yang lain',
        BackendError.oldSession =>
          'Kamu sudah lama masuk. Keluar dulu, masuk lagi, lalu coba lagi',
        BackendError.badEmail => 'Emailnya nggak bisa dipakai. Cek lagi ya',
        BackendError.emailTaken => 'Email itu sudah dipakai akun lain',
        BackendError.tooMany => 'Terlalu sering mencoba. Tunggu sebentar ya',
        BackendError.other => 'Ada yang salah. Coba lagi',
      };
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      error = problem;
    });
  }
}
