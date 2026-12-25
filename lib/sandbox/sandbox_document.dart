import 'dart:convert';

import '../logic/content.dart';

/// One run of the learner's code.
class SandboxJob {
  const SandboxJob(this.program, {this.checks = const [], this.limitMs = 2000});

  final CodeProgram program;
  final List<Check> checks;

  /// How long the code may run before a loop is stopped.
  final int limitMs;
}

/// Shown when a loop had to be stopped; the harness prints the same text.
const loopMessage =
    'Kodemu kelamaan jalan, mungkin ada loop yang nggak berhenti';

const _csp =
    "default-src 'none'; script-src 'unsafe-inline'; "
    "style-src 'unsafe-inline'; img-src data:; "
    "form-action 'none'; base-uri 'none'";

/// The page a sandbox loads: the shared [harness] plus [job] as data.
/// Nothing may follow the last script, or unfinished code would swallow it.
String sandboxDocument(String harness, SandboxJob job, int run) {
  final data = jsonEncode({
    'run': run,
    'language': job.program.language,
    'code': job.program.code,
    'html': job.program.html,
    'checks': [for (final c in job.checks) c.toJson()],
    'limitMs': job.limitMs,
  }).replaceAll('<', r'\u003c');
  return '<!DOCTYPE html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<meta http-equiv="Content-Security-Policy" content="$_csp">'
      '<script>$harness</script><script>__start($data)</script>';
}

sealed class SandboxMessage {
  const SandboxMessage();
}

/// The harness has started.
class SandboxReady extends SandboxMessage {
  const SandboxReady();
}

/// Whether the page is larger than its box.
class PageSize extends SandboxMessage {
  const PageSize({required this.scrolls});
  final bool scrolls;
}

class ConsoleLine extends SandboxMessage {
  const ConsoleLine(this.text, {this.isError = false});
  final String text;
  final bool isError;
}

class SandboxReport extends SandboxMessage {
  const SandboxReport(
    this.passed, {
    this.timedOut = false,
    this.failedToLoad = false,
  });

  /// One result per check of the job, in order.
  final List<bool> passed;

  /// The code was stopped for running too long.
  final bool timedOut;

  /// The sandbox itself never started.
  final bool failedToLoad;

  bool get allPassed => !timedOut && !failedToLoad && !passed.contains(false);
}

/// Reads a message for [run]; null for anything else, since the learner's
/// code can post messages too.
SandboxMessage? decodeMessage(String raw, int run) {
  final Object? m;
  try {
    m = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  return switch (m) {
    {'run': final r} when r != run => null,
    {'type': 'ready', 'run': _} => const SandboxReady(),
    {
      'type': 'console',
      'run': _,
      'level': final String level,
      'text': final String text,
    } =>
      ConsoleLine(text, isError: level == 'error'),
    {'type': 'size', 'run': _, 'scrolls': final bool scrolls} => PageSize(
      scrolls: scrolls,
    ),
    {
      'type': 'report',
      'run': _,
      'passed': final List<Object?> passed,
      'timedOut': final bool timedOut,
    }
        when passed.every((p) => p is bool) =>
      SandboxReport(passed.cast<bool>(), timedOut: timedOut),
    _ => null,
  };
}
