import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';

void main() {
  // The bundled Lexend font is OFL licensed; ship its licence text.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Lexend',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(const CodagameApp());
}

class CodagameApp extends StatefulWidget {
  const CodagameApp({super.key});

  @override
  State<CodagameApp> createState() => _CodagameAppState();
}

class _CodagameAppState extends State<CodagameApp> {
  final _router = createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Codagame',
      theme: buildTheme(Palette.light, Brightness.light),
      darkTheme: buildTheme(Palette.dark, Brightness.dark),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
