import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/rewards.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../widgets/editor_sample.dart';
import '../widgets/panel.dart';
import '../widgets/unsent_dialog.dart';

/// Pengaturan: the account, the daily goal and the editor's colours.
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
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: progress,
                builder: (context, _) => _ThemePanel(progress),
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

class _ThemePanel extends StatelessWidget {
  const _ThemePanel(this.progress);

  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final won = Reward.values.where(
      (r) => progress.openedBoxes.contains(r.chapterId),
    );
    // A radio's value can't be null, so the standard theme is ''.
    Widget option(String id, String name, Reward? reward) =>
        RadioListTile<String>(
          value: id,
          contentPadding: EdgeInsets.zero,
          horizontalTitleGap: 8,
          title: Text(name, style: text.bodyMedium),
          // Large text needs the room for the name.
          secondary: MediaQuery.withNoTextScaling(
            child: EditorSample('<h1>', reward: reward),
          ),
        );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tema editor', style: text.titleMedium),
          const SizedBox(height: 4),
          if (won.isEmpty)
            Text(
              'Tema baru ada di kotak hadiah tiap bab. Kotaknya terbuka '
              'setelah semua pelajaran di bab itu selesai.',
              style: text.bodyMedium,
            )
          else ...[
            Text('Warna untuk editor kode', style: text.bodyMedium),
            const SizedBox(height: 4),
            RadioGroup<String>(
              groupValue: progress.editorTheme ?? '',
              onChanged: (id) =>
                  progress.setEditorTheme(id!.isEmpty ? null : id),
              // The ripple needs a Material of its own inside the panel.
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    option('', 'Bawaan', null),
                    for (final r in won) option(r.chapterId, r.themeName, r),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
