import 'package:kodelima/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 'monospace' is not a real font on Flutter web, so code needs a bundled one.
  testWidgets('the code font ships with the app', (tester) async {
    final manifest = await rootBundle.loadString('FontManifest.json');
    expect(manifest, contains('"$codeFont"'));
  });
}
