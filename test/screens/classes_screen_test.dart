import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/screens/classes_screen.dart';
import 'package:kodelima/screens/lesson_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

void main() {
  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  testWidgets('lists every class closed, with its size or progress', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    expect(find.text('Bab A'), findsOneWidget);
    expect(find.text('3 pelajaran'), findsOneWidget);
    expect(find.text('Bab B'), findsOneWidget);
    expect(find.text('React'), findsOneWidget);
    expect(find.text('Segera hadir'), findsNWidgets(2));
    expect(find.text('Pelajaran satu'), findsNothing);
  });

  testWidgets('a started class shows its progress', (tester) async {
    await pumpApp(tester, '/classes', progress: await testStore({'a/01-one'}));
    expect(find.text('1 dari 3 selesai'), findsOneWidget);
  });

  testWidgets('a class opens in place and a lesson starts from it', (
    tester,
  ) async {
    await pumpApp(tester, '/classes');
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran dua'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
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

  testWidgets('an opened class stays open through a search', (tester) async {
    await pumpApp(tester, '/classes');
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await search(tester, 'react');
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsOneWidget);
    expect(find.byTooltip('Hapus pencarian'), findsNothing);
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
