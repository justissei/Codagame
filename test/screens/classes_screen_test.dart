import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/screens/class_screen.dart';
import 'package:kodelima/screens/classes_screen.dart';
import 'package:kodelima/screens/lesson_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

void main() {
  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  testWidgets('lists every class as a card, with its size or progress', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('3 pelajaran'), findsOneWidget);
    expect(find.text('Bab B'), findsOneWidget);
    expect(find.text('React'), findsOneWidget);
    expect(find.text('Segera hadir'), findsNWidgets(2));
    expect(find.byIcon(Icons.widgets_outlined), findsOneWidget);
    expect(find.text('Pelajaran satu'), findsNothing);
  });

  testWidgets('a started class shows its progress', (tester) async {
    await pumpApp(tester, '/classes', progress: await testStore({'a/01-one'}));
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
  });

  testWidgets('cards stand two by two, one by one with large text', (
    tester,
  ) async {
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    for (final (size, scale, sideBySide) in [
      (const Size(320, 640), 1.0, true),
      (const Size(390, 844), 1.0, true),
      (const Size(390, 844), 2.0, false),
    ]) {
      await pumpApp(tester, '/classes', size: size, textScale: scale);
      expect(top('Bab A') == top('Bab B'), sideBySide, reason: '$size $scale');
    }
  });

  testWidgets('a class opens on its page and a lesson starts from it', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOneWidget);
    await leaveLesson(tester);
    expect(find.byType(ClassScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassesScreen), findsOneWidget);
  });

  testWidgets('search ignores case and spaces and reads lesson titles', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    await search(tester, ' bab b ');
    expect(find.text('Bab B'), findsOneWidget);
    expect(find.text('Bab A'), findsNothing);
    expect(find.text('React'), findsNothing);
    await search(tester, 'pelajaran TIGA');
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('Bab B'), findsNothing);
    await search(tester, 'react');
    expect(find.text('React'), findsOneWidget);
    expect(find.text('Bab A'), findsNothing);
  });

  testWidgets('the search box stays at the top however few classes match', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    double top() => tester.getTopLeft(find.byType(TextField)).dy;
    final before = top();
    expect(before, lessThan(100));
    await search(tester, 'react');
    expect(top(), before);
  });

  testWidgets('loose words show the classes that match most of them', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    await search(tester, 'belajar react');
    expect(find.text('React'), findsOneWidget);
    expect(find.text('Bab A'), findsNothing);
    await search(tester, 'tiga  pelajaran');
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('Bab B'), findsNothing);
    await search(tester, 'react tiga');
    expect(find.text('React'), findsOneWidget);
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('Bab B'), findsNothing);
  });

  testWidgets('everyday searches find the real classes', (tester) async {
    final course = await tester.runAsync(
      () => loadCourse((p) => File(p).readAsString()),
    );
    await pumpApp(tester, '/classes', course: course);
    const all = ['HTML dasar', 'CSS dasar', 'JavaScript dasar', 'React'];
    for (final (query, found) in [
      ('js', {'JavaScript dasar'}),
      ('java script', {'JavaScript dasar'}),
      ('belajar html', {'HTML dasar'}),
      ('dasar html', {'HTML dasar'}),
      ('html css', {'HTML dasar', 'CSS dasar'}),
      ('masak', <String>{}),
    ]) {
      await search(tester, query);
      expect(
        all.where((t) => find.text(t).evaluate().isNotEmpty).toSet(),
        found,
        reason: query,
      );
    }
  });

  testWidgets('the keyboard stays away after a lesson opened from a search', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    await search(tester, 'bab a');
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    await leaveLesson(tester);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassesScreen), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('nothing found says so and offers all classes', (tester) async {
    await pumpApp(tester, '/classes');
    await search(tester, 'masak');
    expect(
      find.text('Belum ada kelas yang cocok dengan "masak".'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tampilkan semua kelas'));
    await tester.pumpAndSettle();
    expect(find.text('Bab A'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await pumpApp(
      tester,
      '/classes',
      size: const Size(320, 568),
      textScale: 2,
      keyboard: 250,
    );
    await search(tester, 'bab');
    expect(tester.takeException(), isNull);
  });
}
