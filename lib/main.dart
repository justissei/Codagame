import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart' show Ticker;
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
import 'theme/motion.dart' show TapOrigin;
import 'theme/palette.dart';
import 'widgets/skeleton.dart';
import 'widgets/theme_fade.dart';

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
  final _typed = Completer<void>();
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
    // The name is typed to the end, however fast the rest is.
    widget.load().then(
      (loaded) async {
        await _typed.future;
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
        // Blending the colours rebuilds every screen in each frame.
        themeAnimationStyle: AnimationStyle.noAnimation,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: _locales,
        routerConfig: router,
        builder: (_, child) => _SystemBars(
          child: ThemeFade(
            theme: widget.theme,
            child: TapOrigin(child: child!),
          ),
        ),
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
      builder: (_, _) => _SystemBars(
        child: _failed
            ? const _LoadError()
            : _Loading(onTyped: _typed.complete),
      ),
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

/// Types the app's name while it loads.
class _Loading extends StatefulWidget {
  const _Loading({required this.onTyped});

  final VoidCallback onTyped;

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading>
    with SingleTickerProviderStateMixin {
  static const _name = 'Kodelima';

  static const _typing = 500, _done = _typing + 200;

  /// Loading makes the first frames slow. Each counts for this long at most,
  /// so the name takes longer then, but is never skipped.
  static const _longest = Duration(milliseconds: 20);

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  Duration _shownFor = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration now) {
    final frame = now - _last;
    _last = now;
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _shownFor = still
          ? const Duration(milliseconds: _done)
          : _shownFor + (frame < _longest ? frame : _longest);
    });
    if (_shownFor.inMilliseconds < _done) return;
    _ticker.stop();
    widget.onTyped();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme.headlineSmall!;
    return Scaffold(
      body: Semantics(
        label: 'Memuat pelajaran',
        excludeSemantics: true,
        // Only seen when loading takes longer than the name.
        child: _shownFor.inMilliseconds >= _done
            ? const HomeSkeleton()
            : Center(child: _word(p, text)),
      ),
    );
  }

  Widget _word(Palette p, TextStyle text) {
    final typed = (_shownFor.inMilliseconds / _typing).clamp(0.0, 1.0);
    final shown = (Curves.easeOut.transform(typed) * _name.length).ceil();
    // The rest is there but unseen, so the name does not shift.
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: _name.substring(0, shown)),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: SizedBox(
              width: 0,
              height: 36,
              child: OverflowBox(
                maxWidth: 3,
                alignment: Alignment.centerLeft,
                child: ColoredBox(
                  color: p.action,
                  child: const SizedBox(width: 3, height: 36),
                ),
              ),
            ),
          ),
          TextSpan(
            text: _name.substring(shown),
            style: const TextStyle(color: Colors.transparent),
          ),
        ],
      ),
      style: text.copyWith(fontSize: 36),
    );
  }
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
