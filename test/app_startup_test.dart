import 'dart:async';

import 'package:codagame/logic/content.dart';
import 'package:codagame/main.dart';
import 'package:codagame/store/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  testWidgets('shows loading then home', (tester) async {
    final done = Completer<(Course, ProgressStore)>();
    await tester.pumpWidget(CodagameApp(load: () => done.future));
    expect(find.bySemanticsLabel('Memuat pelajaran'), findsOneWidget);

    done.complete((testCourse(), await testStore()));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsOneWidget);
  });

  testWidgets('shows error when content fails', (tester) async {
    await tester.pumpWidget(
      CodagameApp(load: () async => throw const FormatException('bad')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran gagal dimuat'), findsOneWidget);
  });

  testWidgets('opens the address the app was started with', (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        '/lesson/a/02-two';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final done = Completer<(Course, ProgressStore)>();
    await tester.pumpWidget(CodagameApp(load: () => done.future));
    done.complete((testCourse(), await testStore()));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
  });
}
