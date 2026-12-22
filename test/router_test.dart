import 'package:codagame/screens/placeholder_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixtures.dart';

void main() {
  const placeholders = {
    '/path': 'Peta jalur',
    '/project/html-basics': 'Mini proyek html-basics',
    '/reward/html-basics': 'Kotak hadiah',
    '/auth': 'Masuk',
    '/settings': 'Pengaturan',
  };

  for (final MapEntry(key: url, value: title) in placeholders.entries) {
    testWidgets('$url shows "$title" as a header', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, url);
      final header = find.descendant(
        of: find.byType(PlaceholderScreen),
        matching: find.text(title),
      );
      expect(header, findsOneWidget);
      expect(
        tester.getSemantics(header),
        isSemantics(label: title, isHeader: true),
      );
      handle.dispose();
    });
  }

  testWidgets('/ shows Beranda', (tester) async {
    await pumpApp(tester, '/');
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('known lesson id with a slash opens the lesson', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    expect(find.text('Pelajaran satu'), findsOneWidget);
  });

  for (final url in ['/lesson/a/nope', '/lesson/a/nope/done', '/abc']) {
    testWidgets('$url shows not-found', (tester) async {
      await pumpApp(tester, url);
      expect(find.text('Halaman nggak ketemu'), findsOneWidget);
    });
  }

  testWidgets('not-found links back home', (tester) async {
    await pumpApp(tester, '/abc');
    await tester.tap(find.text('Balik ke beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  for (final url in ['/', '/path', '/settings']) {
    testWidgets('$url shows the bottom navigation', (tester) async {
      await pumpApp(tester, url);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  }

  for (final url in ['/lesson/a/01-one', '/auth']) {
    testWidgets('$url is full screen without navigation', (tester) async {
      await pumpApp(tester, url);
      expect(find.byType(NavigationBar), findsNothing);
    });
  }

  testWidgets('nav switches between Jalur and Pengaturan', (tester) async {
    await pumpApp(tester, '/');
    await tester.tap(find.text('Jalur'));
    await tester.pumpAndSettle();
    expect(find.text('Peta jalur'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pengaturan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(PlaceholderScreen),
        matching: find.text('Pengaturan'),
      ),
      findsOneWidget,
    );
  });
}
