import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/screens/class_screen.dart';
import 'package:kodelima/widgets/road_stop.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

const _firstChapter = {'a/01-one', 'a/02-two', 'a/03-three'};

void main() {
  testWidgets('every class is a card on the road', (tester) async {
    await pumpApp(
      tester,
      '/path',
      course: testCourse(secondChapter: true),
      progress: await testStore(_firstChapter),
      size: const Size(390, 1200),
    );
    expect(find.text('Pelajaran satu'), findsNothing);
    final stops = tester.widgetList<RoadStop>(find.byType(RoadStop)).toList();
    expect(
      [for (final s in stops) (s.state, s.progress, s.isLast)],
      [
        (StopState.finished, 1.0, false),
        (StopState.current, 0.0, false),
        (StopState.ahead, 0.0, true),
      ],
    );
  });

  testWidgets('a passed exam fills the road and opens the next class', (
    tester,
  ) async {
    final store = await testStore();
    await pumpApp(
      tester,
      '/path',
      course: testCourse(secondChapter: true),
      progress: store,
      size: const Size(390, 1200),
    );
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    await store.passExam('a');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.text('Lulus ujian'), findsOneWidget);
    final stops = tester.widgetList<RoadStop>(find.byType(RoadStop)).toList();
    expect(
      [for (final s in stops.take(2)) (s.state, s.progress)],
      [(StopState.finished, 1.0), (StopState.current, 0.0)],
    );
  });

  testWidgets('a class from the road keeps following the road', (tester) async {
    final store = await testStore();
    await pumpApp(tester, '/path', progress: store);
    await tester.tap(find.text('Bab A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai belajar'));
    await tester.pumpAndSettle();
    expect(store.recent, ['roadmap/Fullstack']);
    await leaveLesson(tester);
    expect(find.byType(ClassScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Fullstack'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await pumpApp(
      tester,
      '/path',
      size: const Size(320, 480),
      textScale: 2,
      mode: ThemeMode.dark,
      progress: await testStore({'a/01-one'}),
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
      isSemantics(isButton: true),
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
