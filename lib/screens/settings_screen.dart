import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../widgets/panel.dart';
import '../widgets/unsent_dialog.dart';

/// Pengaturan: for now only the account.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.account});

  final AccountSync account;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Pengaturan',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (account.available) ...[
                const SizedBox(height: 24),
                ListenableBuilder(
                  listenable: account,
                  builder: (context, _) => _AccountPanel(account),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _AccountPanel extends StatefulWidget {
  const _AccountPanel(this.account);

  final AccountSync account;

  @override
  State<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<_AccountPanel> {
  bool _leaving = false;

  Future<void> _signOut() async {
    final account = widget.account;
    setState(() => _leaving = true);
    if (!await account.signOut() &&
        mounted &&
        await confirmDiscardUnsent(
          context,
          account.unsent,
          confirm: 'Tetap keluar',
        )) {
      await account.signOut(discardUnsent: true);
    }
    if (mounted) setState(() => _leaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final text = Theme.of(context).textTheme;
    final unsent = account.unsent;

    final (title, body, signIn) = switch (account) {
      AccountSync(signedIn: false) => (
        'Progresmu baru ada di perangkat ini',
        'Masuk pakai email biar ikut ke HP dan komputer lain.',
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
        unsent > 0
            ? '$unsent pelajaran belum terkirim. Dikirim sendiri begitu ada '
                  'internet.'
            : account.failed
            ? 'Belum tersambung. Nanti dicoba lagi sendiri.'
            : 'Semua progres tersimpan',
        null,
      ),
    };

    return Panel(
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
          ],
          if (account.signedIn) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _leaving ? null : _signOut,
                child: Text(_leaving ? 'Sebentar...' : 'Keluar'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
