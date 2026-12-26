import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/editor_look.dart';
import '../logic/forum.dart';
import '../logic/reminder.dart';
import '../logic/sync.dart';
import '../store/app_theme_store.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/row_group.dart';
import '../widgets/settings_page.dart';

/// Pengaturan: one row per category, each with what is set there now.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.progress,
    required this.account,
    required this.appTheme,
    required this.canRemind,
    required this.forum,
  });

  final ProgressStore progress;
  final AccountSync account;
  final AppTheme appTheme;
  final bool canRemind;
  final Forum forum;

  String get _account => switch (account) {
    AccountSync(signedIn: false) => 'Belum masuk',
    AccountSync(sessionEnded: true) => 'Sesimu habis',
    AccountSync(:final unsentWork?) => '$unsentWork belum terkirim',
    AccountSync(failed: true) => 'Belum tersambung',
    // The email itself shows only inside Akun.
    _ => 'Sudah masuk',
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, account, appTheme, forum]),
    builder: (context, _) => SettingsPage(
      title: 'Pengaturan',
      fallback: '/profile',
      children: [
        RowGroup(
          children: [
            if (account.available)
              _row(
                context,
                Icons.manage_accounts_outlined,
                'Akun',
                _account,
                'account',
              ),
            _row(
              context,
              Icons.school_outlined,
              'Belajar',
              _learning,
              'learning',
            ),
            _row(
              context,
              Icons.palette_outlined,
              'Tampilan',
              _display,
              'display',
            ),
            if (account.available)
              _row(
                context,
                Icons.visibility_outlined,
                'Visibilitas',
                switch (forum.me?.isPrivate) {
                  true => 'Akun privat',
                  false => 'Akun publik',
                  null => 'Akun privat dan yang diblokir',
                },
                'visibility',
              ),
          ],
        ),
      ],
    ),
  );

  Widget _row(
    BuildContext context,
    IconData icon,
    String name,
    String summary,
    String page,
  ) => GroupRow(
    leading: Icon(
      icon,
      color: Theme.of(context).extension<Palette>()!.inkMuted,
    ),
    title: name,
    note: summary,
    onTap: () => context.push('/settings/$page'),
  );
}
