import 'package:kodelima/screens/not_found_screen.dart';
import 'package:kodelima/screens/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_sandbox.dart';
import 'support/fixtures.dart';

void main() {
  testWidgets('/project opens the mini project of the class', (tester) async {
    FakeSandbox.install();
    await pumpApp(tester, '/project/a', course: projectCourse());
    expect(find.text('Mini proyek: Kartu'), findsOneWidget);
  });

  testWidgets('/project of a class without one is not found', (tester) async {
    await pumpApp(tester, '/project/b');
    expect(find.byType(NotFoundScreen), findsOneWidget);
  });

  testWidgets('/ shows Beranda', (tester) async {
    await pumpApp(tester, '/');
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('/auth leads to Profil without an account server', (
    tester,
  ) async {
    await pumpApp(tester, '/auth');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Profil'), findsWidgets);
  });

  testWidgets('known lesson id with a slash opens the lesson', (tester) async {
    await pumpApp(tester, '/lesson/a/01-one');
    expect(find.text('Pelajaran satu'), findsOneWidget);
  });

  for (final url in [
    '/lesson/a/nope',
    '/lesson/a/nope/done',
    '/reward/nope',
    '/class/nope/done',
    // A chapter without a reward has no box.
    '/reward/a',
    '/abc',
  ]) {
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

  for (final url in ['/', '/classes', '/path', '/rewards', '/profile']) {
    testWidgets('$url shows the bottom navigation', (tester) async {
      await pumpApp(tester, url);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  }

  for (final url in ['/lesson/a/01-one']) {
    testWidgets('$url is full screen without navigation', (tester) async {
      await pumpApp(tester, url);
      expect(find.byType(NavigationBar), findsNothing);
    });
  }

  testWidgets('nav switches between Jalur and Profil', (tester) async {
    await pumpApp(tester, '/');
    await tester.tap(navTab('Jalur'));
    await tester.pumpAndSettle();
    expect(find.text('Fullstack'), findsOneWidget);

    await tester.tap(navTab('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
  });
}
