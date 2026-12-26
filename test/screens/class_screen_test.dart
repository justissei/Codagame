import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/screens/class_screen.dart';
import 'package:kodelima/screens/classes_screen.dart';
import 'package:kodelima/screens/lesson_screen.dart';
import 'package:kodelima/widgets/class_card.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/screens/auth_screen.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:kodelima/widgets/class_list.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';

const _firstChapter = {'a/01-one', 'a/02-two', 'a/03-three'};

/// The lessons whose card has the outline of the next one.
List<String> _outlined(WidgetTester tester) => [
  for (final title in ['Pelajaran satu', 'Pelajaran dua', 'Pelajaran tiga'])
    if (_card(tester, title).shape case RoundedRectangleBorder(
      side: BorderSide(style: BorderStyle.solid),
    ))
      title,
];

Material _card(WidgetTester tester, String title) => tester.widget<Material>(
  find.ancestor(of: find.text(title), matching: find.byType(Material)).first,
);

void main() {
  testWidgets('shows the class, its progress and its lessons', (tester) async {
    await pumpApp(tester, '/class/a', progress: await testStore({'a/01-one'}));
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('Desc'), findsOneWidget);
    expect(find.text('1 dari 3 pelajaran selesai'), findsOneWidget);
    expect(find.text('Selesai · 3 menit'), findsOneWidget);
    expect(find.text('3 menit'), findsNWidgets(2));
    expect(_outlined(tester), ['Pelajaran dua']);
    expect(_card(tester, 'Pelajaran dua').color, Palette.light.surface);
  });

  testWidgets('one button starts, goes on, and leaves when all is done', (
    tester,
  ) async {
    for (final (done, label) in [
      (<String>{}, 'Mulai belajar'),
      ({'a/01-one'}, 'Lanjutkan belajar'),
      (_firstChapter, null),
    ]) {
      await pumpApp(tester, '/class/a', progress: await testStore(done));
      expect(
        find.byType(FilledButton),
        label == null ? findsNothing : findsOneWidget,
      );
      if (label != null) expect(find.text(label), findsOneWidget);
    }
    await pumpApp(tester, '/class/a', progress: await testStore({'a/01-one'}));
    await tester.tap(find.text('Lanjutkan belajar'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(find.text('Penjelasan singkat.'), findsOneWidget);
  });

  testWidgets('an announced class says so and has no button', (tester) async {
    await pumpApp(tester, '/classes');
    await tester.tap(find.text('React'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassScreen), findsOneWidget);
    expect(find.text('Komponen'), findsOneWidget);
    expect(find.textContaining('Segera hadir'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('pulling it down closes it, a short pull does not', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await tester.timedDrag(
      find.byType(ClassList),
      const Offset(0, 80),
      const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClassScreen), findsOneWidget);
    expect(find.byType(ClassesScreen), findsNothing, reason: 'covered again');

    final finger = await tester.startGesture(const Offset(195, 300));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(ClassesScreen), findsOneWidget, reason: 'shows below');
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.byType(ClassScreen), findsNothing);
    expect(find.byType(ClassesScreen), findsOneWidget);
  });

  testWidgets('pulling back up in the same touch keeps it open', (
    tester,
  ) async {
    await pumpApp(tester, '/class/a');
    final finger = await tester.startGesture(const Offset(195, 300));
    for (final dy in [30.0, 60.0, 60.0, 60.0, -60.0, -60.0, -60.0]) {
      await finger.moveBy(Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.byType(ClassScreen), findsOneWidget);
  });

  testWidgets('the icon grows out of the card', (tester) async {
    await pumpApp(tester, '/classes');
    await tester.tap(find.text('Bab A'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final width = tester.getSize(find.byType(ClassArt).last).width;
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ClassArt)), const Size(350, 160));
    expect(width, 350, reason: 'the page keeps the place of the flying icon');
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    for (final url in ['/class/a', '/class/React']) {
      await pumpApp(
        tester,
        url,
        size: const Size(320, 480),
        textScale: 2,
        mode: ThemeMode.dark,
      );
      expect(tester.takeException(), isNull);
    }
  });

  for (final (mode, p) in [
    (ThemeMode.light, Palette.light),
    (ThemeMode.dark, Palette.dark),
  ]) {
    testWidgets('only "Selesai" is green in ${mode.name} mode', (tester) async {
      Map<String, Color?> colors(Finder text) {
        final found = <String, Color?>{};
        void visit(InlineSpan span, TextStyle? above) {
          final style = above?.merge(span.style) ?? span.style;
          if (span is! TextSpan) return;
          if (span.text case final part?) found[part] = style?.color;
          for (final child in span.children ?? const <InlineSpan>[]) {
            visit(child, style);
          }
        }

        visit(tester.renderObject<RenderParagraph>(text).text, null);
        return found;
      }

      await pumpApp(
        tester,
        '/class/a',
        progress: await testStore({'a/01-one'}),
        mode: mode,
      );
      expect(colors(find.text('Selesai · 3 menit')), {
        'Selesai': p.success,
        ' · ': p.inkMuted,
        '3 menit': p.inkMuted,
      });
    });
  }

  testWidgets('a lesson done out of order leaves the first gap as next', (
    tester,
  ) async {
    await pumpApp(tester, '/class/a', progress: await testStore({'a/02-two'}));
    expect(_outlined(tester), ['Pelajaran satu']);
  });

  testWidgets('a locked lesson says what comes first and leads there', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, '/class/a');
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(2));
    expect(
      tester.getSemantics(find.text('Pelajaran dua')),
      isSemantics(label: 'Pelajaran dua, 3 menit, terkunci', isButton: true),
    );
    semantics.dispose();
    await tester.tap(find.text('Pelajaran tiga'));
    await tester.pumpAndSettle();
    expect(find.text('Selesaikan "Pelajaran satu" dulu.'), findsOneWidget);
    await tester.tap(find.text('Buka pelajarannya'));
    await tester.pumpAndSettle();
    expect(find.text('Penjelasan singkat.'), findsOneWidget);
    await leaveLesson(tester);
    expect(find.byType(ClassScreen), findsOneWidget);
  });

  testWidgets('on the roadmap a class waits for the one before', (
    tester,
  ) async {
    final course = testCourse(secondChapter: true);
    await pumpApp(tester, '/class/b?from=path', course: course);
    const what = 'Selesaikan kelas Bab A dulu, atau lulus ujiannya.';
    expect(find.text(what), findsOneWidget);
    expect(find.text('Sudah bisa? Ambil ujian'), findsNothing);
    await tester.tap(find.text('Bab dua, satu'));
    await tester.pumpAndSettle();
    expect(find.text(what), findsNWidgets(2));
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Bab A'));
    await tester.pumpAndSettle();
    expect(find.text('Mulai belajar'), findsOneWidget);
    expect(find.text('Sudah bisa? Ambil ujian'), findsOneWidget);

    await pumpApp(
      tester,
      '/class/b',
      course: course,
      progress: await testStore(),
    );
    expect(find.text(what), findsNothing, reason: 'opened from Kelas');
    expect(find.text('Mulai belajar'), findsOneWidget);
    expect(find.text('Sudah bisa? Ambil ujian'), findsNothing);
  });

  testWidgets('the address of a locked lesson leads to its class', (
    tester,
  ) async {
    final course = testCourse(secondChapter: true);
    for (final (url, opens) in [
      ('/lesson/b/01-next', false),
      ('/lesson/b/01-next?from=class', true),
      ('/lesson/a/02-two', false),
    ]) {
      await pumpApp(tester, url, course: course, progress: await testStore());
      expect(
        find.byType(LessonScreen),
        opens ? findsOneWidget : findsNothing,
        reason: url,
      );
      expect(find.byType(ClassScreen), opens ? findsNothing : findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('repeating a lesson does not promise XP again', (tester) async {
    await pumpApp(tester, '/class/a');
    for (final repeat in [false, true]) {
      await tester.tap(find.text('Pelajaran satu'));
      await tester.pumpAndSettle();
      if (repeat) {
        await tester.tap(find.text('Pelajari ulang'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Benar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cek jawaban'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('+10 XP'), repeat ? findsNothing : findsOneWidget);
      expect(
        find.text('Pelajaran ini sudah pernah selesai, jadi XP-mu tetap.'),
        repeat ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.text('Balik ke beranda'));
      await tester.pumpAndSettle();
      await tester.tap(navTab('Kelas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bab A'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('one finished lesson at a time offers to repeat', (tester) async {
    await pumpApp(
      tester,
      '/class/a',
      progress: await testStore({'a/01-one', 'a/02-two'}),
    );
    final button = find.text('Pelajari ulang');
    expect(button, findsNothing);
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    final first = tester.getTopLeft(button).dy;
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    expect(tester.getTopLeft(button).dy, greaterThan(first));
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
  });

  testWidgets('the repeat button scrolls into view', (tester) async {
    await pumpApp(
      tester,
      '/class/a',
      progress: await testStore(_firstChapter),
      size: const Size(390, 492),
    );
    await tester.ensureVisible(find.text('Pelajaran tiga'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran tiga'));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(FilledButton)).dy,
      lessThanOrEqualTo(492),
    );
  });

  testWidgets('the repeat button is smaller than the lesson title', (
    tester,
  ) async {
    await pumpApp(tester, '/class/a', progress: await testStore({'a/01-one'}));
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    expect(
      fontSizeOf(tester, find.text('Pelajari ulang')),
      lessThan(fontSizeOf(tester, find.text('Pelajaran satu'))),
    );
    final button = find.widgetWithText(FilledButton, 'Pelajari ulang');
    expect(tester.getSize(button).height, 48, reason: 'touch area');
    expect(
      tester.getTopLeft(button).dx,
      tester.getTopLeft(find.text('Pelajaran satu')).dx,
    );
    expect(
      tester
          .getSize(find.descendant(of: button, matching: find.byType(Material)))
          .height,
      36,
    );
  });

  testWidgets('opening a lesson pushes the ones below down bit by bit', (
    tester,
  ) async {
    await pumpApp(tester, '/class/a', progress: await testStore({'a/01-one'}));
    double below() => tester.getTopLeft(find.text('Pelajaran dua')).dy;
    final closed = below();
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final halfway = below();
    await tester.pumpAndSettle();
    final open = below();
    expect(halfway, inExclusiveRange(closed, open));

    await tester.tap(find.text('Pelajaran satu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(below(), inExclusiveRange(closed, open));
    await tester.pumpAndSettle();
    expect(below(), closed);
  });

  testWidgets('reduced motion opens a lesson at once', (tester) async {
    await pumpApp(
      tester,
      '/class/a',
      progress: await testStore({'a/01-one'}),
      reduceMotion: true,
    );
    double below() => tester.getTopLeft(find.text('Pelajaran dua')).dy;
    final closed = below();
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pump();
    await tester.pump();
    final open = below();
    expect(open, greaterThan(closed));
    await tester.pumpAndSettle();
    expect(below(), open);
  });

  testWidgets('a guest sees which lessons need an account', (tester) async {
    final progress = await testStore(_firstChapter);
    await pumpApp(
      tester,
      '/class/b',
      course: testCourse(secondChapter: true),
      progress: progress,
      account: AccountSync(progress, backend: FakeBackend(), xpOf: (_) => 10),
    );
    expect(find.text('Perlu masuk'), findsOneWidget);
    await tester.tap(find.text('Bab dua, satu'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('screen readers hear one button with the lesson state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, '/class/a', progress: await testStore({'a/01-one'}));
    expect(
      tester.getSemantics(find.text('Pelajaran satu')),
      isSemantics(
        label: 'Pelajaran satu, Selesai, 3 menit',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Pelajaran dua')),
      isSemantics(label: 'Pelajaran dua, 3 menit, berikutnya'),
    );
    expect(
      tester.getSemantics(find.text('Mini proyek: Proyek')),
      isSemantics(
        label: 'Mini proyek: Proyek, Segera hadir',
        isButton: false,
        hasTapAction: false,
      ),
    );
    handle.dispose();
  });
}
