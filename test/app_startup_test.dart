import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kodelima/main.dart';
import 'package:kodelima/store/app_theme_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/widgets/skeleton.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_backend.dart';
import 'support/fixtures.dart';

Future<Loaded> _loaded({
  Future<Backend?> Function()? connect,
  Set<String> done = const {},
}) async {
  final course = testCourse();
  final progress = await testStore(done);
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
    await tester.pumpWidget(
      KodelimaApp(theme: AppTheme(), load: () => done.future),
    );
    expect(find.bySemanticsLabel('Memuat pelajaran'), findsOneWidget);
    final loading = find.byType(Scaffold);
    expect(Localizations.localeOf(tester.element(loading)), const Locale('id'));

    // The name is typed first; a skeleton follows when loading takes longer.
    // However slow the frames are, every one shows a bit more of it.
    final typed = <String>{};
    while (find.byType(HomeSkeleton).evaluate().isEmpty) {
      final word = tester.widget<RichText>(find.byType(RichText)).text;
      word.visitChildren((span) {
        if (span is TextSpan && span.text != null) typed.add(span.text!);
        return span is! TextSpan || span.text == null;
      });
      expect(typed.length, lessThan(20));
      await tester.pump(const Duration(milliseconds: 800));
    }
    expect(typed, containsAll(['K', 'Kod', 'Kodeli', 'Kodelima']));

    done.complete(await _loaded());
    await tester.pumpAndSettle();
    expect(find.textContaining('Pelajaran satu'), findsOneWidget);
  });

  testWidgets('shows error when content fails', (tester) async {
    await tester.pumpWidget(
      KodelimaApp(
        theme: AppTheme(),
        load: () async => throw const FormatException('bad'),
      ),
    );
    await tester.pumpAndSettle();
    final failed = find.text('Pelajaran gagal dimuat');
    expect(failed, findsOneWidget);
    expect(Localizations.localeOf(tester.element(failed)), const Locale('id'));
  });

  testWidgets('opens the address the app was started with', (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        '/lesson/a/02-two';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final done = Completer<Loaded>();
    await tester.pumpWidget(
      KodelimaApp(theme: AppTheme(), load: () => done.future),
    );
    done.complete(await _loaded(done: {'a/01-one'}));
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran dua'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
  });

  testWidgets('starts when the account server throws', (tester) async {
    await tester.pumpWidget(
      KodelimaApp(
        theme: AppTheme(),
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
        theme: AppTheme(),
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
        theme: AppTheme(),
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

  testWidgets('the chosen theme is there from the first frame, and changes '
      'at once with its status bar icons', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final theme = AppTheme(ThemeMode.dark);
    final done = Completer<Loaded>();
    await tester.pumpWidget(KodelimaApp(theme: theme, load: () => done.future));
    Brightness shown() =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
    Brightness? icons() => SystemChrome.latestStyle?.statusBarIconBrightness;
    expect((shown(), icons()), (Brightness.dark, Brightness.light));

    done.complete(await _loaded());
    await tester.pumpAndSettle();
    expect((shown(), icons()), (Brightness.dark, Brightness.light));

    await theme.choose(ThemeMode.light);
    await tester.pump();
    expect(shown(), Brightness.light, reason: 'built once, under the picture');
    expect(find.byType(RawImage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing);
    expect((shown(), icons()), (Brightness.light, Brightness.dark));

    await theme.choose(ThemeMode.system);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect((shown(), icons()), (Brightness.dark, Brightness.light));
  });

  testWidgets("the phone's theme does not tint its buttons under the app", (
    tester,
  ) async {
    await tester.pumpWidget(
      KodelimaApp(
        theme: AppTheme(ThemeMode.light),
        load: () => Completer<Loaded>().future,
      ),
    );
    final style = SystemChrome.latestStyle!;
    expect(style.systemNavigationBarIconBrightness, Brightness.dark);
    expect(style.systemNavigationBarContrastEnforced, isFalse);
  });

  testWidgets("Flutter's own words are Indonesian too", (tester) async {
    await tester.pumpWidget(KodelimaApp(theme: AppTheme(), load: _loaded));
    await tester.pumpAndSettle();
    // What TalkBack reads on the bottom menu.
    expect(find.bySemanticsLabel(RegExp('Tab 2 dari 5')), findsOneWidget);

    // The menu over a text field.
    await tester.tap(navTab('Kelas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'html');
    await tester.longPress(find.byType(EditableText));
    await tester.pumpAndSettle();
    expect(find.text('Pilih semua'), findsOneWidget);
  });
}
