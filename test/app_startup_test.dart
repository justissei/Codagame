import 'dart:async';
import 'dart:ui';

import 'package:kodelima/main.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';
import 'support/fixtures.dart';

Future<Loaded> _loaded({Future<Backend?> Function()? connect}) async {
  final course = testCourse();
  final progress = await testStore();
  return (
    course,
    progress,
    await openAccount(course, progress, connect ?? () async => null),
    null,
  );
}

void main() {
  testWidgets('shows loading then home', (tester) async {
    final done = Completer<Loaded>();
    await tester.pumpWidget(KodelimaApp(load: () => done.future));
    expect(find.bySemanticsLabel('Memuat pelajaran'), findsOneWidget);

    done.complete(await _loaded());
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran satu'), findsOneWidget);
  });

  testWidgets('shows error when content fails', (tester) async {
    await tester.pumpWidget(
      KodelimaApp(load: () async => throw const FormatException('bad')),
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
    final done = Completer<Loaded>();
    await tester.pumpWidget(KodelimaApp(load: () => done.future));
    done.complete(await _loaded());
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
  });

  testWidgets('starts when the account server throws', (tester) async {
    await tester.pumpWidget(
      KodelimaApp(
        load: () => _loaded(connect: () async => throw StateError('down')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('starts within 3 seconds when the server never answers', (
    tester,
  ) async {
    await tester.pumpWidget(
      KodelimaApp(
        load: () => _loaded(connect: () => Completer<Backend?>().future),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
  });

  testWidgets('does not wait for the first sync, and syncs on resume', (
    tester,
  ) async {
    final progress = await testStore();
    await progress.adopt('A');
    final hold = Completer<void>();
    final backend = FakeBackend(userId: 'A')..holdFetch = hold;
    final course = testCourse();
    await tester.pumpWidget(
      KodelimaApp(
        load: () async => (
          course,
          progress,
          await openAccount(course, progress, () async => backend),
          null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan pelajaran'), findsOneWidget);
    expect(backend.fetches, 1);
    hold.complete();
    await tester.pump();

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(backend.fetches, 2);
  });
}
