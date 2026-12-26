import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/exercises/code_edit_exercise.dart';
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/rewards.dart';
import 'package:kodelima/screens/path_screen.dart';
import 'package:kodelima/screens/reward_screen.dart';
import 'package:kodelima/screens/settings_display_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/code_editor.dart';
import 'package:kodelima/widgets/reward_box.dart';
import 'package:kodelima/widgets/sticker_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

const _done = {'a/01-one', 'a/02-two', 'a/03-three'};
const _box = 'html-basics';

void main() {
  late ProgressStore progress;

  Future<void> open(
    WidgetTester tester,
    String url, {
    Set<String> done = _done,
    bool opened = false,
    bool reduceMotion = false,
    Size size = const Size(390, 844),
    double textScale = 1,
    Course? course,
  }) async {
    progress = await testStore(done);
    if (opened) await progress.claim(_box);
    await pumpApp(
      tester,
      url,
      course: course ?? rewardCourse(),
      progress: progress,
      reduceMotion: reduceMotion,
      size: size,
      textScale: textScale,
    );
  }

  double opening(WidgetTester tester) =>
      tester.widget<RewardBox>(find.byType(RewardBox)).opening.value;
  final stickers = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is StickerPainter,
  );

  testWidgets('a locked box says what is missing', (tester) async {
    await open(tester, '/reward/$_box', done: {'a/01-one'});
    expect(find.text('Kotak ini masih terkunci'), findsOneWidget);
    expect(find.textContaining('Sekarang 1 dari 3.'), findsOneWidget);
    expect(find.text('Buka kotak'), findsNothing);
    expect(opening(tester), 0);
  });

  testWidgets('opens, shows the reward and puts the theme to use', (
    tester,
  ) async {
    await open(tester, '/reward/$_box');
    expect(find.textContaining('Kebun malam'), findsNothing);
    await tester.tap(find.text('Buka kotak'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(opening(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(opening(tester), 1);
    expect(progress.openedBoxes, {_box});
    expect(find.text('Tema editor "Kebun malam"'), findsOneWidget);
    expect(find.textContaining('Kurung siku'), findsOneWidget);
    expect(find.textContaining('satu pelindung streak'), findsOneWidget);
    expect(progress.streak.freezes, 1);

    expect(progress.editorTheme, isNull);
    await tester.tap(find.text('Pakai tema ini'));
    await tester.pumpAndSettle();
    expect(progress.editorTheme, _box);
    expect(find.text('Tema ini sedang dipakai di editor.'), findsOneWidget);
    expect(find.text('Pakai tema ini'), findsNothing);

    await tester.tap(find.text('Balik ke jalur'));
    await tester.pumpAndSettle();
    expect(find.byType(PathScreen), findsOneWidget);
  });

  testWidgets('opens at once with reduced motion', (tester) async {
    await open(tester, '/reward/$_box', reduceMotion: true);
    await tester.tap(find.text('Buka kotak'));
    await tester.pump();
    expect(opening(tester), 1);
  });

  testWidgets('a box opened before is open from the start', (tester) async {
    await open(tester, '/reward/$_box', opened: true);
    expect(opening(tester), 1);
    expect(find.text('Buka kotak'), findsNothing);
  });

  for (final (name, done, opened) in [
    ('locked', <String>{}, false),
    ('ready', _done, false),
    ('opened', _done, true),
  ]) {
    testWidgets('$name fits a small screen with large text', (tester) async {
      await open(
        tester,
        '/reward/$_box',
        done: done,
        opened: opened,
        size: const Size(320, 480),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text(name == 'ready' ? 'Buka kotak' : 'Balik ke jalur'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the class shows the box, and Koleksi the sticker once opened', (
    tester,
  ) async {
    await open(tester, '/path');
    await tester.tap(find.text('HTML dasar'));
    await tester.pumpAndSettle();
    expect(stickers, findsNothing);
    expect(find.text('Siap dibuka'), findsOneWidget);
    await tester.tap(find.text('Kotak hadiah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka kotak'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Sudah dibuka'), findsOneWidget);
    expect(stickers, findsNothing, reason: 'the class has icons');
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(navTab('Koleksi'));
    await tester.pumpAndSettle();
    // In its own row; the one above shows the sticker for the finished class.
    expect(stickers, findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is ClassStickerPainter,
      ),
      findsOneWidget,
    );
  });

  testWidgets('a class without a reward shows no box', (tester) async {
    await open(tester, '/class/a', done: {}, course: testCourse());
    expect(find.text('Kotak hadiah'), findsNothing);
  });

  testWidgets('the class result leads to a box that is ready', (tester) async {
    await open(tester, '/lesson/a/03-three/done');
    await tester.tap(find.text('Lihat hasil kelas'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buka kotak hadiah'));
    await tester.pumpAndSettle();
    expect(find.byType(RewardScreen), findsOneWidget);
    await tester.tap(find.text('Buka kotak'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Buka kotak hadiah'), findsNothing);
  });

  testWidgets('the summary is silent about a locked box', (tester) async {
    await open(tester, '/lesson/a/01-one/done', done: {'a/01-one'});
    expect(find.text('Buka kotak hadiah'), findsNothing);
  });

  testWidgets('Pengaturan explains themes before the first box', (
    tester,
  ) async {
    await open(tester, '/settings/display');
    expect(find.textContaining('kotak hadiah tiap kelas'), findsOneWidget);
    expect(find.byType(RadioListTile<String>), findsNothing);
  });

  testWidgets('Pengaturan switches the theme and back', (tester) async {
    await open(tester, '/settings/display', opened: true);
    await tester.ensureVisible(find.text('Kebun malam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kebun malam'));
    await tester.pumpAndSettle();
    expect(progress.editorTheme, _box);
    await tester.tap(find.text('Bawaan'));
    await tester.pumpAndSettle();
    expect(progress.editorTheme, isNull);
  });

  testWidgets('the theme list fits a small screen with large text', (
    tester,
  ) async {
    await open(
      tester,
      '/settings/display',
      opened: true,
      size: const Size(320, 480),
      textScale: 1.5,
    );
    await tester.scrollUntilVisible(
      find.text('Kebun malam'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(DisplaySettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the editor wears the theme', (tester) async {
    FakeSandbox.install();
    progress = await testStore();
    await progress.claim(_box);
    await progress.setEditorTheme(_box);
    await pumpApp(
      tester,
      '/lesson/a/01',
      progress: progress,
      course: courseOf(const [
        Chapter(
          id: 'a',
          title: 'Bab A',
          icon: Icons.code,
          description: 'Desc',
          miniProject: 'Proyek',
          lessons: [
            Lesson(
              id: 'a/01',
              title: 'Satu',
              icon: Icons.code,
              minutes: 3,
              xp: 10,
              steps: [
                CodeEditStep(
                  id: 'e1',
                  prompt: 'Tulis judul?',
                  hints: ['Pakai h1.'],
                  language: 'html',
                  starter: '<p>Halo</p>',
                  solution: '<h1>Aku</h1>',
                  checks: [
                    Check(
                      kind: 'selectorExists',
                      label: 'Ada judul',
                      message: 'Belum ada judul',
                      args: {'selector': 'h1'},
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ]),
    );
    Palette paletteAt(Finder f) =>
        Theme.of(tester.element(f)).extension<Palette>()!;
    final inside = paletteAt(
      find.descendant(
        of: find.byType(CodeEditor),
        matching: find.byType(EditableText),
      ),
    );
    expect(inside.surface, Reward.html.surface);
    expect(inside.ink, Reward.html.ink);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.style.color, Reward.html.ink);
    expect(paletteAt(find.byType(CodeEditExercise)), Palette.light);
  });
}
