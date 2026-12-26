import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../widgets/confirm.dart';
import '../widgets/row_group.dart';
import '../widgets/settings_page.dart';
import '../widgets/unsent_dialog.dart';

/// Akun: the email and its sync, the password, and signing out.
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key, required this.account});

  final AccountSync account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: account,
    builder: (context, _) => SettingsPage(
      title: 'Akun',
      children: [
        RowGroup(
          children: [
            _AccountPanel(account),
            if (account.signedIn) ...const [
              GroupRow(
                title: 'Verifikasi dua langkah (2FA)',
                note: 'Segera hadir',
              ),
              GroupRow(title: 'Nomor HP', note: 'Segera hadir'),
            ],
          ],
        ),
        if (account.signedIn) _SignOutButton(account),
      ],
    ),
  );
}

class _AccountPanel extends StatelessWidget {
  const _AccountPanel(this.account);

  final AccountSync account;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unsent = account.unsentWork;

    final (title, body, signIn) = switch (account) {
      AccountSync(signedIn: false) => (
        'Belum masuk',
        'Masuk pakai email biar progresmu ikut ke HP lain.',
        'Masuk',
      ),
      AccountSync(sessionEnded: true) => (
        'Sesimu habis',
        'Masuk lagi biar progres barumu ikut terkirim. '
            'Pelajaran tetap bisa dibuka.',
        'Masuk lagi',
      ),
      _ => (
        account.email ?? 'Akunmu',
        unsent != null
            ? '$unsent belum terkirim. Nanti dicoba lagi sendiri.'
            : account.failed
            ? 'Belum tersambung. Nanti dicoba lagi sendiri.'
            : 'Semua progres tersimpan',
        null,
      ),
    };

    return GroupBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(body, style: text.bodyMedium),
          if (signIn != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push('/auth'),
              child: Text(signIn),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  style: smallButton,
                  onPressed: () => context.push('/settings/email'),
                  child: const Text('Ganti email'),
                ),
                FilledButton(
                  style: smallButton,
                  onPressed: () => context.push('/settings/password'),
                  child: Text(
                    account.hasPassword ? 'Ganti password' : 'Atur password',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SignOutButton extends StatefulWidget {
  const _SignOutButton(this.account);

  final AccountSync account;

  @override
  State<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<_SignOutButton> {
  bool _leaving = false;

  Future<void> _signOut() async {
    final account = widget.account;
    final sure = await confirm(
      context,
      title: 'Keluar dari akun?',
      message:
          '${account.unsentWork != null ? 'Progres yang belum terkirim dikirim dulu. ' : 'Progresmu tersimpan di akun dan balik lagi waktu kamu masuk. '}'
          'Kode mini proyek dan pengaturan di HP ini ikut terhapus.',
      yes: 'Keluar',
    );
    if (!mounted || !sure) return;
    setState(() => _leaving = true);
    if (!await account.signOut() &&
        mounted &&
        await confirmDiscardUnsent(
          context,
          account.unsentWork ?? 'Progres',
          confirm: 'Tetap keluar',
        )) {
      await account.signOut(discardUnsent: true);
    }
    if (mounted) setState(() => _leaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return FilledButton(
      style: filledStyle(p.danger, p.onDanger, p.ink),
      onPressed: _leaving ? null : _signOut,
      child: Text(_leaving ? 'Sebentar...' : 'Keluar'),
    );
  }
}
