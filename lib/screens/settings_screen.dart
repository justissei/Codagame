import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/reminder.dart';
import '../logic/rewards.dart';
import '../logic/sync.dart';
import '../store/app_theme_store.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/tap_row.dart';

/// Pengaturan: one row per category, each with what is set there now.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.progress,
    required this.account,
    required this.appTheme,
    required this.canRemind,
  });

  final ProgressStore progress;
  final AccountSync account;
  final AppTheme appTheme;
  final bool canRemind;

  String get _account => switch (account) {
    AccountSync(available: false) => 'Nama pengguna',
    AccountSync(signedIn: false) => 'Belum masuk',
    AccountSync(sessionEnded: true) => 'Sesimu habis',
    AccountSync(:final unsent) when unsent > 0 =>
      '$unsent pelajaran belum terkirim',
    AccountSync(failed: true) => 'Belum tersambung',
    AccountSync(:final email) => email ?? 'Akunmu',
  };

  String get _learning {
    final goal = 'Target ${progress.goal} pelajaran';
    if (!canRemind) return goal;
    final reminder = progress.reminder;
    return reminder == null
        ? '$goal, pengingat mati'
        : '$goal, pengingat ${clock(reminder)}';
  }

  String get _display {
    final editor = Reward.of(progress.editorTheme)?.themeName ?? 'Bawaan';
    return '${themeModeName(appTheme.value)}, editor $editor';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: Listenable.merge([progress, account, appTheme]),
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: Rise.all([
                Semantics(
                  header: true,
                  child: Text(
                    'Pengaturan',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 24),
                _Row(Icons.person_outline, 'Akun', _account, 'account'),
                const SizedBox(height: 12),
                _Row(Icons.school_outlined, 'Belajar', _learning, 'learning'),
                const SizedBox(height: 12),
                _Row(Icons.palette_outlined, 'Tampilan', _display, 'display'),
              ]),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.name, this.summary, this.page);

  final IconData icon;
  final String name;
  final String summary;
  final String page;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return TapCard(
      label: '$name, $summary',
      onTap: () => context.push('/settings/$page'),
      child: Row(
        spacing: 16,
        children: [
          Icon(icon, color: p.inkMuted),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: text.titleMedium),
                Text(summary, style: text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: p.inkMuted),
        ],
      ),
    );
  }
}
