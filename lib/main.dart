import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'logic/content.dart';
import 'logic/rewards.dart';
import 'logic/phone_reminders.dart';
import 'logic/reminder.dart';
import 'logic/sync.dart';
import 'router.dart';
import 'store/app_theme_store.dart';
import 'store/progress_store.dart';
import 'supabase/backend.dart';
import 'supabase/supabase_backend.dart';
import 'theme/app_theme.dart';
import 'theme/palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  // Before the first frame, so a dark app never flashes light.
  runApp(KodelimaApp(theme: await AppTheme.load()));
}

/// The reminders are null where the app can't send any.
typedef Loaded = (Course, ProgressStore, AccountSync, Reminders?);

Future<Loaded> _loadFromAssets() async {
  final course = await loadCourse(rootBundle.loadString);
  final progress = await ProgressStore.load();
  final account = await openAccount(course, progress, connectBackend);
  final reminders = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? PhoneReminders()
      : null;
  if (reminders != null) keepReminders(progress, reminders);
  return (course, progress, account, reminders);
}

/// Accounts are extra: when the server client fails or stalls, the app opens
/// without them. The first sync runs in the background.
Future<AccountSync> openAccount(
  Course course,
  ProgressStore progress,
  Future<Backend?> Function() connect,
) async {
  Backend? backend;
  try {
    backend = await connect().timeout(const Duration(seconds: 3));
  } catch (e) {
    debugPrint('Accounts are unavailable: $e');
  }
  final account = AccountSync(
    progress,
    backend: backend,
    xpOf: (id) => switch (course.lessonById(id)) {
      null => 0,
      final lesson => xpFor(lesson, progress),
    },
  );
  unawaited(account.sync());
  return account;
}

class KodelimaApp extends StatefulWidget {
  const KodelimaApp({
    super.key,
    required this.theme,
    this.load = _loadFromAssets,
  });

  final AppTheme theme;
  final Future<Loaded> Function() load;

  @override
  State<KodelimaApp> createState() => _KodelimaAppState();
}

class _KodelimaAppState extends State<KodelimaApp> {
  GoRouter? _router;
  ProgressStore? _progress;
  AccountSync? _account;
  late final AppLifecycleListener _lifecycle;
  bool _failed = false;
  // The address the app was opened at (a web link); kept for the router,
  // because the loading screen below would otherwise reset it to "/".
  final _start = WidgetsBinding.instance.platformDispatcher.defaultRouteName;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _progress?.refreshDay();
        _account?.sync();
      },
    );
    widget.load().then(
      (loaded) {
        final (course, progress, account, reminders) = loaded;
        if (mounted) {
          setState(() {
            _progress = progress;
            _account = account;
            _router = createRouter(
              initialLocation: _start,
              course: course,
              progress: progress,
              account: account,
              reminders: reminders,
              appTheme: widget.theme,
            );
          });
        }
      },
      onError: (Object e, StackTrace s) {
        debugPrint('Content failed to load: $e\n$s');
        if (mounted) setState(() => _failed = true);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.theme,
    builder: (context, mode, _) => _app(mode),
  );

  Widget _app(ThemeMode mode) {
    final theme = buildTheme(Palette.light, Brightness.light);
    final darkTheme = buildTheme(Palette.dark, Brightness.dark);
    final router = _router;
    if (router != null) {
      return MaterialApp.router(
        title: 'Kodelima',
        theme: theme,
        darkTheme: darkTheme,
        themeMode: mode,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: _locales,
        routerConfig: router,
        builder: (_, child) => _SystemBars(child: child!),
      );
    }
    return MaterialApp(
      title: 'Kodelima',
      theme: theme,
      darkTheme: darkTheme,
      themeMode: mode,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: _locales,
      // No navigator here, so the start address is left for the router.
      builder: (_, _) =>
          _SystemBars(child: _failed ? const _LoadError() : const _Loading()),
    );
  }
}

/// The language of Flutter's own words, like "Salin", and of TalkBack's voice.
const _locales = [Locale('id')];

/// The clock and battery stay readable when the app's theme isn't the phone's.
class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bar = Theme.of(context).extension<Palette>()!.surface;
    final icons = dark ? Brightness.light : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: bar,
        systemNavigationBarIconBrightness: icons,
        // Android's own layer there follows the phone's theme, not the app's.
        systemNavigationBarContrastEnforced: false,
      ),
      child: child,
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
