import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../widgets/panel.dart';
import '../widgets/unsent_dialog.dart';

/// Pengaturan: the account and the daily goal.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.progress,
    required this.account,
  });

  final ProgressStore progress;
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
                const SizedBox(height: 12),
              ] else
                const SizedBox(height: 24),
              ListenableBuilder(
                listenable: progress,
                builder: (context, _) => _GoalPanel(progress),
              ),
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
        'Masuk pakai email biar ikut ke HP lain.',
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
            ? '$unsent pelajaran belum terkirim. Nanti dicoba lagi sendiri.'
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

class _GoalPanel extends StatelessWidget {
  const _GoalPanel(this.progress);

  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Target harian', style: text.titleMedium),
          const SizedBox(height: 4),
          Text('Berapa pelajaran sehari?', style: text.bodyMedium),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (var n = 1; n <= 5; n++)
                ButtonSegment(
                  value: n,
                  label: Text('$n', semanticsLabel: '$n pelajaran'),
                ),
            ],
            selected: {progress.goal},
            onSelectionChanged: (picked) => progress.setGoal(picked.single),
          ),
          const SizedBox(height: 16),
          Text(
            'Pelindung streak: ${progress.streak.freezes} dari $maxFreezes. '
            'Kamu dapat satu tiap $activeDaysPerFreeze hari aktif. Kalau '
            'bolong sehari, satu terpakai otomatis.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}
