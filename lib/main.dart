import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'logic/content.dart';
import 'router.dart';
import 'store/progress_store.dart';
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

Future<(Course, ProgressStore)> _loadFromAssets() async =>
    (await loadCourse(rootBundle.loadString), await ProgressStore.load());

class CodagameApp extends StatefulWidget {
  const CodagameApp({super.key});

  @override
  State<CodagameApp> createState() => _CodagameAppState();
}

class _CodagameAppState extends State<CodagameApp> {
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    _loadFromAssets().then((loaded) {
      final (course, progress) = loaded;
      setState(
        () => _router = createRouter(course: course, progress: progress),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = _router;
    // Task 6 adds the loading and error screens.
    if (router == null) return const SizedBox.shrink();
    return MaterialApp.router(
      title: 'Codagame',
      theme: buildTheme(Palette.light, Brightness.light),
      darkTheme: buildTheme(Palette.dark, Brightness.dark),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
