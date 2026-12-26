import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/widgets/forum_parts.dart';
import 'package:kodelima/widgets/sandbox_preview.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';

void main() {
  const asked = 'Bedanya strong sama b apa sih?';

  testWidgets('a question in the chat opens its page, where one replies', (
    tester,
  ) async {
    await pumpApp(tester, '/');
    await tester.tap(find.byTooltip('Forum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(asked));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan'), findsOneWidget);
    expect(find.text('Belum dibalas'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Coba cek MDN ');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();
    expect(find.text('Coba cek MDN'), findsOneWidget);
    expect(find.text('1 balasan'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.widgetWithText(QuestionCard, asked),
        matching: find.textContaining('1 balasan'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a project runs and shows its code', (tester) async {
    FakeSandbox.install();
    await pumpApp(tester, '/forum');
    await tester.tap(find.text('Project'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sinta.b').last);
    await tester.pumpAndSettle();
    expect(find.byType(SandboxPreview), findsOneWidget);
    await tester.ensureVisible(find.text('Lihat kodenya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat kodenya'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Halo, aku Sinta'), findsOneWidget);
  });

  for (final part in ['Chat', 'Tanya', 'Project']) {
    testWidgets('$part fits a small screen with large text', (tester) async {
      await pumpApp(
        tester,
        '/forum',
        size: const Size(320, 480),
        textScale: 1.5,
      );
      await tester.tap(find.text(part));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
