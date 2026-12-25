import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'platform_sandbox.dart';
import 'sandbox_document.dart';

/// Makes the iframe or WebView; tests put a fake here.
@visibleForTesting
PlatformSandbox Function({
  required bool hidden,
  required ValueChanged<String> onMessage,
})
platformSandboxFactory = createPlatformSandbox;

/// Runs the learner's code, one job at a time, and collects its console.
class SandboxSession extends ChangeNotifier {
  /// [hidden] runs code without [view] being shown. A session that is not
  /// hidden only runs on the web while [view] is on screen.
  SandboxSession({required this.hidden}) {
    _open();
  }

  final bool hidden;
  late PlatformSandbox _platform;
  final List<ConsoleLine> _console = [];
  Completer<SandboxReport?>? _pending;
  Timer? _timer;
  bool _started = false;
  bool _loading = true;
  int _run = 0;

  // Shared, so a message from a replaced sandbox never matches a later run.
  static int _lastRun = 0;

  List<ConsoleLine> get console => List.unmodifiable(_console);

  /// Nothing has been shown yet, not even a failure.
  bool get loading => _loading;

  Widget get view =>
      KeyedSubtree(key: ObjectKey(_platform), child: _platform.view);

  void _open() =>
      _platform = platformSandboxFactory(hidden: hidden, onMessage: _receive);

  /// The result of [job], or null when a newer run or [dispose] replaced it.
  Future<SandboxReport?> run(SandboxJob job) {
    _finish(null);
    final done = _pending = Completer();
    final run = _run = ++_lastRun;
    _started = false;
    rootBundle.loadString('assets/sandbox/harness.js').then((harness) {
      if (_pending != done) return;
      _timer = Timer(
        const Duration(seconds: 10),
        () => _replace(const SandboxReport([], failedToLoad: true)),
      );
      _platform.load(sandboxDocument(harness, job, run));
    });
    return done.future;
  }

  void _receive(String raw) {
    switch (decodeMessage(raw, _run)) {
      case SandboxReady():
        _console.clear();
        _loading = false;
        // Only the first time: a page that keeps reloading must not win time.
        if (_pending != null && !_started) {
          _started = true;
          _timer?.cancel();
          _timer = Timer(const Duration(seconds: 3), () {
            _console.add(const ConsoleLine(loopMessage, isError: true));
            _replace(const SandboxReport([], timedOut: true));
          });
        }
        notifyListeners();
      case final ConsoleLine line:
        _console.add(line);
        notifyListeners();
      case PageSize(:final scrolls):
        _platform.scrolls = scrolls;
      case final SandboxReport report:
        _finish(report);
      case null:
    }
  }

  /// Gives up on a sandbox that does not answer and starts a fresh one.
  void _replace(SandboxReport report) {
    _platform.dispose();
    _open();
    _loading = false;
    _finish(report);
    notifyListeners();
  }

  void _finish(SandboxReport? report) {
    _timer?.cancel();
    _pending?.complete(report);
    _pending = null;
  }

  @override
  void dispose() {
    _finish(null);
    _run = -1;
    _platform.dispose();
    super.dispose();
  }
}
