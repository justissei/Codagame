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
  // The bundled fonts are OFL licensed; ship their licence texts.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Lexend',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(
      [codeFont],
      await rootBundle.loadString(
        'assets/fonts/OFL-AtkinsonHyperlegibleMono.txt',
      ),
    );
  });
  runApp(const CodagameApp());
}

Future<(Course, ProgressStore)> _loadFromAssets() async =>
    (await loadCourse(rootBundle.loadString), await ProgressStore.load());

class CodagameApp extends StatefulWidget {
  const CodagameApp({super.key, this.load = _loadFromAssets});

  final Future<(Course, ProgressStore)> Function() load;

  @override
  State<CodagameApp> createState() => _CodagameAppState();
}

class _CodagameAppState extends State<CodagameApp> {
  GoRouter? _router;
  bool _failed = false;
  // The address the app was opened at (a web link); kept for the router,
  // because the loading screen below would otherwise reset it to "/".
  final _start = WidgetsBinding.instance.platformDispatcher.defaultRouteName;

  @override
  void initState() {
    super.initState();
    widget.load().then(
      (loaded) {
        final (course, progress) = loaded;
        if (mounted) {
          setState(
            () => _router = createRouter(
              initialLocation: _start,
              course: course,
              progress: progress,
            ),
          );
        }
      },
      onError: (Object e, StackTrace s) {
        debugPrint('Content failed to load: $e\n$s');
        if (mounted) setState(() => _failed = true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = buildTheme(Palette.light, Brightness.light);
    final darkTheme = buildTheme(Palette.dark, Brightness.dark);
    final router = _router;
    if (router != null) {
      return MaterialApp.router(
        title: 'Codagame',
        theme: theme,
        darkTheme: darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: router,
      );
    }
    return MaterialApp(
      title: 'Codagame',
      theme: theme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      // No navigator here, so the start address is left for the router.
      builder: (_, _) => _failed ? const _LoadError() : const _Loading(),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Semantics(
        label: 'Memuat pelajaran',
        child: CircularProgressIndicator(
          color: Theme.of(context).extension<Palette>()!.action,
        ),
      ),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Pelajaran gagal dimuat',
                    style: text.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Coba tutup lalu buka lagi aplikasinya.',
                  style: text.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
