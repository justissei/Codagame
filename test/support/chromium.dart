import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:kodelima/sandbox/sandbox_document.dart';

/// Runs sandbox jobs in a real headless browser, set up like the web app: a
/// sandboxed iframe in a page that may not load other frames.
class Chromium {
  Chromium._(this._server, this._harness);

  static Future<Chromium> start() async {
    final harness = File('assets/sandbox/harness.js').readAsStringSync();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final c = Chromium._(server, harness);
    server.listen(c._serve);
    c._profile = Directory.systemTemp.createTempSync('kodelima_chromium');
    c._process = await Process.start(_executable(), [
      '--headless=new',
      '--no-first-run',
      '--user-data-dir=${c._profile.path}',
      c.url,
    ]);
    unawaited(c._process.stdout.drain<void>());
    unawaited(c._process.stderr.drain<void>());
    c._socket = await c._connected.future.timeout(const Duration(seconds: 20));
    return c;
  }

  final HttpServer _server;
  final String _harness;
  late final Directory _profile;
  late final Process _process;
  late final WebSocket _socket;
  final _connected = Completer<WebSocket>();
  final _runs =
      <int, (Completer<SandboxReport>, List<ConsoleLine>, List<bool>)>{};
  int _run = 0;

  /// Requests to /hit; code in the sandbox must never cause one.
  int hits = 0;

  String get url => 'http://127.0.0.1:${_server.port}/';

  /// [linger] keeps the page alive after its report, for late messages.
  Future<ChromiumResult> run(
    SandboxJob job, {
    Duration linger = Duration.zero,
  }) async {
    final run = ++_run;
    final done = Completer<SandboxReport>();
    final console = <ConsoleLine>[];
    final sizes = <bool>[];
    _runs[run] = (done, console, sizes);
    _socket.add(
      jsonEncode({'run': run, 'doc': sandboxDocument(_harness, job, run)}),
    );
    try {
      final report = await done.future.timeout(const Duration(seconds: 15));
      await Future<void>.delayed(linger);
      return ChromiumResult(report, console, sizes);
    } finally {
      // Frames share a process, so a stuck one would hang the next test too.
      _socket.add(jsonEncode({'run': run}));
    }
  }

  Future<void> hitFromHost() async {
    _socket.add('{}');
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  Future<void> stop() async {
    _process.kill();
    await _process.exitCode;
    await _server.close(force: true);
    // Chromium's helper processes write for a moment after it has exited.
    for (var tries = 0; _profile.existsSync() && tries < 20; tries++) {
      try {
        _profile.deleteSync(recursive: true);
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  Future<void> _serve(HttpRequest r) async {
    if (r.uri.path == '/ws') {
      final socket = await WebSocketTransformer.upgrade(r);
      socket.listen(_receive);
      _connected.complete(socket);
      return;
    }
    if (r.uri.path.startsWith('/hit')) hits++;
    r.response.headers.contentType = ContentType.html;
    r.response.write(r.uri.path == '/' ? _host : '');
    await r.response.close();
  }

  void _receive(Object? data) {
    final m = jsonDecode(data! as String) as Map<String, Object?>;
    final run = m['run']! as int;
    final raw = m['data'];
    final (done, console, sizes) = _runs[run]!;
    switch (raw is String ? decodeMessage(raw, run) : null) {
      case final SandboxReport report when !done.isCompleted:
        done.complete(report);
      case final ConsoleLine line:
        console.add(line);
      case PageSize(:final scrolls):
        sizes.add(scrolls);
      default:
    }
  }

  static const _host = '''
<!DOCTYPE html>
<meta http-equiv="Content-Security-Policy" content="frame-src 'none'">
<body><script>
const frames = {};
const ws = new WebSocket('ws://' + location.host + '/ws');
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (!m.run) return fetch('/hit');
  if (!m.doc) return frames[m.run].remove();
  const f = frames[m.run] = document.createElement('iframe');
  f.sandbox = 'allow-scripts';
  f.srcdoc = m.doc;
  document.body.append(f);
};
onmessage = (e) => {
  for (const run in frames) {
    if (frames[run].contentWindow === e.source) {
      ws.send(JSON.stringify({ run: +run, data: e.data }));
    }
  }
};
</script>''';

  static String _executable() {
    for (final name in [
      ?Platform.environment['CHROME_EXECUTABLE'],
      'chromium',
      'google-chrome-stable',
      'google-chrome',
    ]) {
      final found = Process.runSync('which', [name]);
      if (found.exitCode == 0) return (found.stdout as String).trim();
    }
    throw StateError(
      'Chromium belum terpasang. Pasang dengan: sudo pacman -S chromium',
    );
  }
}

class ChromiumResult {
  const ChromiumResult(this.report, this.console, this.sizes);
  final SandboxReport report;
  final List<ConsoleLine> console;
  final List<bool> sizes;

  List<String> get texts => [for (final l in console) l.text];
}
