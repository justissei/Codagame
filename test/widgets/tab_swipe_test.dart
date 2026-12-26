import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/screens/classes_screen.dart';
import 'package:kodelima/screens/home_screen.dart';
import 'package:kodelima/screens/path_screen.dart';
import 'package:kodelima/screens/rewards_screen.dart';
import 'package:kodelima/screens/settings_screen.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/widgets/catch_badge.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

int _tab(WidgetTester t) =>
    t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Finder _nav(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

const _left = Offset(-300, 0);
const _right = Offset(300, 0);

void main() {
  Future<void> swipe(WidgetTester t, Offset by) async {
    await t.fling(find.byType(PageView), by, 1000);
    await t.pumpAndSettle();
  }

  testWidgets('swiping moves through the tabs and stops at the ends', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await swipe(tester, _right);
    expect(_tab(tester), 0);
    await swipe(tester, _left);
    expect(find.byType(ClassesScreen), findsOneWidget);
    expect(_tab(tester), 1);
    await swipe(tester, _left);
    expect(find.byType(PathScreen), findsOneWidget);
    expect(_tab(tester), 2);
    await swipe(tester, _left);
    expect(find.byType(RewardsScreen), findsOneWidget);
    expect(_tab(tester), 3);
    await swipe(tester, _left);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(_tab(tester), 4);
    await swipe(tester, _left);
    expect(_tab(tester), 4);
    await swipe(tester, _right);
    expect(_tab(tester), 3);
  });

  testWidgets('every tab is ready before its first visit, unheard', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(SettingsScreen, skipOffstage: false), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Tampilan')), findsNothing);
    await tester.tap(navTab('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Tampilan')), findsOneWidget);
  });

  testWidgets('the neighbour is visible while the finger drags', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    final g = await tester.startGesture(const Offset(350, 400));
    await g.moveBy(const Offset(-30, 0));
    await g.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(find.byType(ClassesScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_tab(tester), 0);
    await g.up();
    await tester.pumpAndSettle();
    expect(_tab(tester), 0, reason: 'a short drag goes back');
  });

  testWidgets('a nav tap slides past the tabs between', (tester) async {
    await pumpApp(tester, '/');
    await tester.tap(navTab('Pengaturan'));
    await tester.pump();
    await tester.pump(); // The slide starts after the frame of the tap.
    await tester.pump(const Duration(milliseconds: 50));
    expect(_tab(tester), 4);
    expect(find.byType(PathScreen), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_tab(tester), 4);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(PathScreen), findsNothing);
  });

  testWidgets('catching the slide midway keeps page and menu together', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await tester.tap(navTab('Pengaturan'));
    await tester.pump();
    await tester.pump(); // The slide starts after the frame of the tap.
    await tester.pump(const Duration(milliseconds: 50));
    final g = await tester.startGesture(const Offset(200, 400));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    final page = tester
        .widget<PageView>(find.byType(PageView))
        .controller!
        .page!;
    expect(page, closeTo(_tab(tester), 0.001));
  });

  testWidgets('a second tap midway never lights up a tab in between', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await tester.tap(navTab('Pengaturan'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(navTab('Beranda'));
    await tester.pump();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_tab(tester), 0);
    }
  });

  testWidgets('only the open tab shows its name; all are read out', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, '/path');
    double shown(String label) => tester
        .widget<FadeTransition>(
          find
              .ancestor(of: _nav(label), matching: find.byType(FadeTransition))
              .first,
        )
        .opacity
        .value;
    expect(shown('Jalur'), 1);
    for (final label in ['Beranda', 'Kelas', 'Koleksi', 'Pengaturan']) {
      expect(shown(label), 0);
      expect(find.bySemanticsLabel(RegExp('^$label')), findsWidgets);
    }
    semantics.dispose();
  });

  testWidgets('a narrow phone gets icons that are still read out', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, '/settings', size: const Size(320, 568));
    final nav = find.byType(NavigationBar);
    expect(
      tester.widget<NavigationBar>(nav).labelBehavior,
      NavigationDestinationLabelBehavior.alwaysHide,
    );
    expect(find.bySemanticsLabel(RegExp('^Kelas')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('reduced motion jumps on a nav tap', (tester) async {
    await pumpApp(tester, '/', reduceMotion: true);
    await tester.tap(navTab('Pengaturan'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('a lesson over a tab closes back to that tab', (tester) async {
    await pumpApp(tester, '/');
    await swipe(tester, _left);
    await swipe(tester, _left);
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelajaran satu'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await leaveLesson(tester);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(_tab(tester), 2);
    expect(find.byType(PathScreen), findsOneWidget);
  });

  testWidgets('the web layout has no swipe', (tester) async {
    await pumpApp(tester, '/', swipeTabs: false);
    expect(find.byType(PageView), findsNothing);
    await tester.tap(_nav('Jalur'));
    await tester.pumpAndSettle();
    expect(find.byType(PathScreen), findsOneWidget);
    expect(_tab(tester), 2);
  });

  testWidgets('Koleksi has a badge only while a box can be opened', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final (done, waits) in [
      (<String>{}, false),
      ({'a/01-one', 'a/02-two', 'a/03-three'}, true),
    ]) {
      await pumpApp(
        tester,
        '/',
        course: rewardCourse(),
        progress: await testStore(done),
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byType(CatchBadge),
        ),
        waits ? findsOneWidget : findsNothing,
      );
      expect(
        find.bySemanticsLabel(RegExp('Ada yang siap dibuka')),
        waits ? findsWidgets : findsNothing,
      );
    }
    semantics.dispose();
  });

  testWidgets('Kelas has a badge until a new class was seen there', (
    tester,
  ) async {
    final chapters = testCourse(secondChapter: true).chapters;
    final course = courseOf(chapters, added: [chapters.last]);
    final badge = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byType(CatchBadge),
    );
    final store = await testStore();
    await pumpApp(tester, '/', course: course, progress: store);
    expect(tester.getSize(badge), const Size.square(10));
    await tester.tap(navTab('Kelas'));
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
    expect(find.text('Baru'), findsOneWidget, reason: 'the card still says it');
    expect((await ProgressStore.load()).seenClasses, {'b'});
  });
}
