import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/editor_look.dart';
import '../logic/reminder.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../logic/sync.dart';
import '../store/app_theme_store.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/row_group.dart';
import '../widgets/sticker_tile.dart';

/// Pengaturan: one row per category, each with what is set there now.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
    required this.appTheme,
    required this.canRemind,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;
  final AppTheme appTheme;
  final bool canRemind;

  String get _account => switch (account) {
    AccountSync(available: false) => 'Nama pengguna',
    AccountSync(signedIn: false) => 'Belum masuk',
    AccountSync(sessionEnded: true) => 'Sesimu habis',
    AccountSync(:final unsentWork?) => '$unsentWork belum terkirim',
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
    final editor = EditorLook.of(progress.editorTheme)?.themeName ?? 'Bawaan';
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
                RowGroup(
                  children: [
                    _row(
                      context,
                      ProfilePhoto(
                        photoOf(course, progress),
                        frame: frameOf(progress),
                      ),
                      'Akun',
                      _account,
                      'account',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                RowGroup(
                  children: [
                    _row(
                      context,
                      const _Icon(Icons.school_outlined),
                      'Belajar',
                      _learning,
                      'learning',
                    ),
                    _row(
                      context,
                      const _Icon(Icons.palette_outlined),
                      'Tampilan',
                      _display,
                      'display',
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _row(
    BuildContext context,
    Widget leading,
    String name,
    String summary,
    String page,
  ) => GroupRow(
    leading: leading,
    title: name,
    note: summary,
    onTap: () => context.push('/settings/$page'),
  );
}

class _Icon extends StatelessWidget {
  const _Icon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, color: Theme.of(context).extension<Palette>()!.inkMuted);
}
