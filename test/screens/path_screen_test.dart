import 'dart:io';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/content.dart';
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
  testWidgets('lists every chapter, lesson and mini project', (tester) async {
    await pumpApp(tester, '/path', progress: await testStore({'a/01-one'}));
    await tester.tap(find.text('Bab B'));
    await tester.pumpAndSettle();
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.text('Pelajaran tiga'), findsOneWidget);
    expect(find.text('Selesai · 3 menit'), findsOneWidget);
    expect(find.text('3 menit'), findsNWidgets(2));
    expect(find.text('Bab B'), findsOneWidget);
    expect(find.text('Mini proyek: Proyek'), findsNWidgets(2));
    expect(_outlined(tester), ['Pelajaran dua']);
  });

  testWidgets('every class and lesson has its icon, each lesson a card', (
    tester,
  ) async {
    final course = await tester.runAsync(
      () => loadCourse((p) => File(p).readAsString()),
    );
    await pumpApp(tester, '/path', course: course);
    for (final icon in [
      Icons.html_outlined,
      Icons.css_outlined,
      Icons.javascript_outlined,
      Icons.web,
      Icons.code,
      Icons.title,
    ]) {
      // The announced classes below may share an icon with a lesson.
      expect(
        find.descendant(
          of: find.byType(ClassList),
          matching: find.byIcon(icon),
        ),
        findsOneWidget,
      );
    }
    final first = _card(tester, 'Apa itu HTML');
    final second = _card(tester, 'Tag dan elemen');
    expect(first, isNot(same(second)));
    expect(second.color, Palette.light.surface);
  });

  testWidgets('the title stays at the top when a class closes', (tester) async {
    await pumpApp(tester, '/path');
    double top() => tester.getTopLeft(find.text('Fullstack')).dy;
    expect(top(), 20);
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsNothing);
    expect(top(), 20);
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
        '/path',
        progress: await testStore({'a/01-one'}),
        mode: mode,
      );
      expect(colors(find.text('Selesai · 3 menit')), {
        'Selesai': p.success,
        ' · ': p.inkMuted,
        '3 menit': p.inkMuted,
      });
      expect(colors(find.text('1 dari 3 selesai')).values, [p.inkMuted]);

      await pumpApp(
        tester,
        '/path',
        progress: await testStore(_firstChapter),
        mode: mode,
      );
      expect(colors(find.text('Selesai')), {'Selesai': p.success});
    });
  }

  testWidgets('a lesson done out of order leaves the first gap as next', (
    tester,
  ) async {
    await pumpApp(tester, '/path', progress: await testStore({'a/02-two'}));
    expect(_outlined(tester), ['Pelajaran satu']);
  });

  testWidgets('a later lesson opens, and closing returns to Jalur', (
    tester,
  ) async {
    await pumpApp(tester, '/path');
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(find.text('Penjelasan singkat.'), findsOneWidget);
    await leaveLesson(tester);
    expect(find.text('Fullstack'), findsOneWidget);
  });

  testWidgets('repeating a lesson does not promise XP again', (tester) async {
    await pumpApp(tester, '/path');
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
      await tester.tap(navTab('Jalur'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('one finished lesson at a time offers to repeat', (tester) async {
    await pumpApp(
      tester,
      '/path',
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
      '/path',
      progress: await testStore(_firstChapter),
      size: const Size(390, 492),
    );
    await tester.ensureVisible(find.text('Pelajaran tiga'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran tiga'));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(FilledButton)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
  });

  testWidgets('the repeat button is smaller than the lesson title', (
    tester,
  ) async {
    await pumpApp(tester, '/path', progress: await testStore({'a/01-one'}));
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    expect(
      fontSizeOf(tester, find.text('Pelajari ulang')),
      lessThan(fontSizeOf(tester, find.text('Pelajaran satu'))),
    );
    final button = find.byType(FilledButton);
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
    await pumpApp(tester, '/path', progress: await testStore({'a/01-one'}));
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
      '/path',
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

  testWidgets('only the current chapter starts open', (tester) async {
    await pumpApp(
      tester,
      '/path',
      course: testCourse(secondChapter: true),
      progress: await testStore(_firstChapter),
    );
    expect(find.text('Bab dua, satu'), findsOneWidget);
    expect(find.text('Pelajaran satu'), findsNothing);

    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.text('Bab dua, satu'), findsOneWidget, reason: 'stays open');

    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsNothing);
  });

  testWidgets('a chapter opened at the bottom scrolls into view', (
    tester,
  ) async {
    await pumpApp(tester, '/path', size: const Size(390, 480));
    await tester.scrollUntilVisible(
      find.text('Bab B'),
      50,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bab B'));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Mini proyek: Proyek').last).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
  });

  testWidgets('a chapter taller than the screen keeps its title in view', (
    tester,
  ) async {
    await pumpApp(
      tester,
      '/path',
      course: testCourse(secondChapter: true),
      progress: await testStore(_firstChapter),
      size: const Size(390, 320),
    );
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bab A')).dy, greaterThanOrEqualTo(0));
  });

  testWidgets('a guest sees which lessons need an account', (tester) async {
    final progress = await testStore(_firstChapter);
    await pumpApp(
      tester,
      '/path',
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
    await pumpApp(tester, '/path', progress: await testStore({'a/01-one'}));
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
      tester.getSemantics(find.text('Bab A')),
      isSemantics(
        label: 'Bab A, 1 dari 3 selesai',
        isButton: true,
        isHeader: true,
        hasExpandedState: true,
        isExpanded: true,
        hasTapAction: true,
      ),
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

  testWidgets('rows are touch sized and fit a small screen with large text', (
    tester,
  ) async {
    await pumpApp(tester, '/path');
    expect(
      tester.getSize(find.widgetWithText(InkWell, 'Pelajaran satu')).height,
      greaterThanOrEqualTo(48),
    );
    await pumpApp(
      tester,
      '/path',
      size: const Size(320, 480),
      textScale: 2,
      mode: ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the first visit chooses a roadmap from cards', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = await testStore();
    await pumpApp(tester, '/path', progress: store, roadmapChosen: false);
    expect(find.text('Pilih roadmap'), findsOneWidget);
    expect(find.text('Ganti roadmap'), findsNothing);
    expect(find.text('Bab A'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Frontend'))),
      isSemantics(label: 'Frontend, Segera hadir, Tampilan', isButton: false),
    );
    await tester.tap(find.text('Frontend'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih roadmap'), findsOneWidget);
    await tester.tap(find.text('Fullstack'));
    await tester.pumpAndSettle();
    expect(store.roadmap, 'Fullstack');
    expect(find.text('1. Dasar web'), findsOneWidget);
    expect(find.text('Bab A'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('announced classes and a part without any say so', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, '/path', size: const Size(390, 1600));
    expect(
      tester.getSemantics(find.bySemanticsLabel('React, Segera hadir')),
      isSemantics(isButton: false),
    );
    expect(find.text('2. Server'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Segera hadir').last).dy,
      greaterThan(tester.getTopLeft(find.text('2. Server')).dy),
    );
    semantics.dispose();
  });

  testWidgets('the roadmap can be changed, or kept with Batal', (tester) async {
    await pumpApp(tester, '/path');
    await tester.tap(find.text('Ganti roadmap'));
    await tester.pumpAndSettle();
    expect(find.text('Dipilih'), findsOneWidget);
    expect(find.text('Bab A'), findsNothing);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Bab A'), findsOneWidget);
  });

  testWidgets('a chosen roadmap that is gone asks again', (tester) async {
    final store = await testStore();
    await store.setRoadmap('Frontend');
    await pumpApp(tester, '/path', progress: store, roadmapChosen: false);
    expect(find.text('Pilih roadmap'), findsOneWidget);
  });

  testWidgets('choosing fits a small screen with large text', (tester) async {
    await pumpApp(
      tester,
      '/path',
      size: const Size(320, 480),
      textScale: 2,
      roadmapChosen: false,
    );
    expect(tester.takeException(), isNull);
  });
}
