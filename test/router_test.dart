import 'package:codagame/router.dart';
import 'package:codagame/screens/placeholder_screen.dart';
import 'package:codagame/theme/app_theme.dart';
import 'package:codagame/theme/palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpAt(WidgetTester tester, String url) async {
  await tester.pumpWidget(
    MaterialApp.router(
      theme: buildTheme(Palette.light, Brightness.light),
      routerConfig: createRouter(initialLocation: url),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const cases = {
    '/path': 'Peta jalur',
    '/lesson/abc': 'Pelajaran abc',
    '/lesson/abc/done': 'Selesai!',
    '/project/html-basics': 'Mini proyek html-basics',
    '/reward/html-basics': 'Kotak hadiah',
    '/auth': 'Masuk',
    '/settings': 'Pengaturan',
  };

  for (final MapEntry(key: url, value: title) in cases.entries) {
    testWidgets('$url shows "$title" as a header', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, url);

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

  testWidgets('unknown url shows not-found and links back home', (
    tester,
  ) async {
    await pumpAt(tester, '/abc');
    expect(find.text('Halaman nggak ketemu'), findsOneWidget);

    await tester.tap(find.text('Balik ke beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('/ shows Beranda', (tester) async {
    await pumpAt(tester, '/');
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  for (final url in ['/', '/path', '/settings']) {
    testWidgets('$url shows the bottom navigation', (tester) async {
      await pumpAt(tester, url);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  }

  for (final url in ['/lesson/x', '/auth']) {
    testWidgets('$url is full screen without navigation', (tester) async {
      await pumpAt(tester, url);
      expect(find.byType(NavigationBar), findsNothing);
    });
  }

  testWidgets('nav switches between Jalur and Pengaturan', (tester) async {
    await pumpAt(tester, '/');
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

  testWidgets('lesson id with a slash shows not-found (decided in M1)', (
    tester,
  ) async {
    await pumpAt(tester, '/lesson/html-basics/01-what-is-html');
    expect(find.text('Halaman nggak ketemu'), findsOneWidget);
  });
}
