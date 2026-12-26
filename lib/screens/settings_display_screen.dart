import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../logic/rewards.dart';
import '../store/app_theme_store.dart';
import '../store/progress_store.dart';
import '../widgets/editor_sample.dart';
import '../widgets/panel.dart';
import '../widgets/settings_page.dart';

/// Tampilan: the app's theme and the editor's colours.
class DisplaySettingsScreen extends StatelessWidget {
  const DisplaySettingsScreen({
    super.key,
    required this.progress,
    required this.appTheme,
  });

  final ProgressStore progress;
  final AppTheme appTheme;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, appTheme]),
    builder: (context, _) => SettingsPage(
      title: 'Tampilan',
      children: [_AppThemePanel(appTheme), _EditorThemePanel(progress)],
    ),
  );
}

class _AppThemePanel extends StatelessWidget {
  const _AppThemePanel(this.appTheme);

  final AppTheme appTheme;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tema aplikasi', style: text.titleMedium),
          const SizedBox(height: 4),
          RadioGroup<ThemeMode>(
            groupValue: appTheme.value,
            onChanged: (mode) => appTheme.choose(mode!),
            // The focus colour needs a Material of its own inside the panel.
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final mode in ThemeMode.values)
                    Pressable(
                      child: RadioListTile<ThemeMode>(
                        value: mode,
                        contentPadding: EdgeInsets.zero,
                        horizontalTitleGap: 8,
                        title: Text(
                          themeModeName(mode),
                          style: text.bodyMedium,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorThemePanel extends StatelessWidget {
  const _EditorThemePanel(this.progress);

  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final won = Reward.values.where(
      (r) => progress.openedBoxes.contains(r.chapterId),
    );
    // A radio's value can't be null, so the standard theme is ''.
    Widget option(String id, String name, Reward? reward) => Pressable(
      child: RadioListTile<String>(
        value: id,
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 8,
        title: Text(name, style: text.bodyMedium),
        // Large text needs the room for the name.
        secondary: MediaQuery.withNoTextScaling(
          child: EditorSample('<h1>', reward: reward),
        ),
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
              'Tema baru ada di kotak hadiah tiap kelas, yang terbuka setelah '
              'semua pelajarannya selesai.',
              style: text.bodyMedium,
            )
          else ...[
            Text('Warna untuk editor kode', style: text.bodyMedium),
            const SizedBox(height: 4),
            RadioGroup<String>(
              groupValue: progress.editorTheme ?? '',
              onChanged: (id) =>
                  progress.setEditorTheme(id!.isEmpty ? null : id),
              // The focus colour needs a Material of its own inside the panel.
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
