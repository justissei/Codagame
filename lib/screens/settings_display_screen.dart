import 'package:material_ui/material_ui.dart';

import '../logic/editor_look.dart';
import '../logic/rewards.dart';
import '../store/app_theme_store.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/editor_sample.dart';
import '../widgets/row_group.dart';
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

/// A card per theme, each with a small picture of the app in it.
class _AppThemePanel extends StatelessWidget {
  const _AppThemePanel(this.appTheme);

  final AppTheme appTheme;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Semantics(
          header: true,
          child: Text(
            'Tema aplikasi',
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
              color: Theme.of(context).extension<Palette>()!.inkMuted,
            ),
          ),
        ),
      ),
      Row(
        spacing: 8,
        children: [
          for (final mode in ThemeMode.values)
            Expanded(
              child: _ThemeCard(
                mode,
                chosen: mode == appTheme.value,
                onTap: () => appTheme.choose(mode),
              ),
            ),
        ],
      ),
    ],
  );
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard(this.mode, {required this.chosen, required this.onTap});

  final ThemeMode mode;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      button: true,
      selected: chosen,
      inMutuallyExclusiveGroup: true,
      label: themeModeName(mode),
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        child: Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: chosen
                ? BorderSide(color: p.action, width: 2)
                : BorderSide(color: p.surface, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                spacing: 8,
                children: [
                  SizedBox(
                    height: 88,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _ThemePicture(mode, p.inkMuted),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      spacing: 4,
                      children: [
                        Text(
                          themeModeName(mode),
                          style: text.bodySmall!.copyWith(
                            color: chosen ? p.ink : p.inkMuted,
                            fontWeight: chosen ? FontWeight.w500 : null,
                          ),
                        ),
                        if (chosen) Icon(Icons.check, size: 16, color: p.ink),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beranda in miniature; half light and half dark for the phone's own theme.
class _ThemePicture extends CustomPainter {
  _ThemePicture(this.mode, this.line);

  final ThemeMode mode;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(8),
    );
    canvas
      ..save()
      ..clipRRect(screen);
    _app(canvas, size, mode == ThemeMode.dark ? Palette.dark : Palette.light);
    if (mode == ThemeMode.system) {
      canvas.clipRect(
        Rect.fromLTRB(size.width / 2, 0, size.width, size.height),
      );
      _app(canvas, size, Palette.dark);
    }
    canvas
      ..restore()
      ..drawRRect(
        screen.deflate(0.5),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke,
      );
  }

  void _app(Canvas canvas, Size size, Palette p) {
    final Size(width: w, height: h) = size;
    void box(double l, double t, double r, double b, double radius, Color c) =>
        canvas.drawRRect(
          RRect.fromLTRBR(l * w, t * h, r * w, b * h, Radius.circular(radius)),
          Paint()..color = c,
        );
    box(0, 0, 1, 1, 0, p.ground);
    box(0.12, 0.12, 0.55, 0.2, 2, p.ink);
    box(0.12, 0.3, 0.88, 0.66, 4, p.surface);
    box(0.2, 0.37, 0.8, 0.42, 2, p.tileSage);
    box(0.2, 0.49, 0.8, 0.6, 3, p.action);
    box(0, 0.82, 1, 1, 0, p.surface);
  }

  @override
  bool shouldRepaint(_ThemePicture old) => mode != old.mode || line != old.line;
}

class _EditorThemePanel extends StatelessWidget {
  const _EditorThemePanel(this.progress);

  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final won = <EditorLook>[
      for (final r in Reward.values)
        if (progress.openedBoxes.contains(r.chapterId)) r,
      for (final t in ShopTheme.values)
        if (t.item.isOwned(progress)) t,
    ];
    // A radio's value can't be null, so the standard theme is ''.
    Widget option(String id, String name, EditorLook? look) => Pressable(
      child: GroupBox(
        padding: EdgeInsets.zero,
        child: RadioListTile<String>(
          value: id,
          contentPadding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
          horizontalTitleGap: 8,
          title: Text(name, style: text.bodyMedium),
          // Large text needs the room for the name.
          secondary: MediaQuery.withNoTextScaling(
            child: EditorSample('<h1>', look: look),
          ),
        ),
      ),
    );
    if (won.isEmpty) {
      return RowGroup(
        title: 'Tema editor',
        children: [
          GroupBox(
            child: Text(
              'Tema baru ada di kotak hadiah tiap kelas, yang terbuka setelah '
              'semua pelajarannya selesai. Ada juga yang dijual di Toko, di '
              'tab Koleksi.',
              style: text.bodyMedium,
            ),
          ),
        ],
      );
    }
    return RadioGroup<String>(
      groupValue: progress.editorTheme ?? '',
      onChanged: (id) => progress.setEditorTheme(id!.isEmpty ? null : id),
      child: RowGroup(
        title: 'Tema editor',
        note: 'Warna untuk editor kode',
        children: [
          option('', 'Bawaan', null),
          for (final r in won) option(r.id, r.themeName, r),
        ],
      ),
    );
  }
}
