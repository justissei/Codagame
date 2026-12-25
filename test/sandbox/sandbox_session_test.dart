import 'dart:io';

import 'package:kodelima/logic/content.dart';
import 'package:kodelima/sandbox/sandbox_document.dart';
import 'package:kodelima/sandbox/sandbox_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_sandbox.dart';

const _job = SandboxJob(CodeProgram(language: 'html', code: '<p>a</p>'));

void main() {
  /// Starts a run and keeps its result; `[null]` once it was replaced.
  List<SandboxReport?> start(SandboxSession s) {
    final results = <SandboxReport?>[];
    s.run(_job).then(results.add);
    return results;
  }

  testWidgets('a report completes the run', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    addTearDown(s.dispose);
    final results = start(s);
    await tester.pump();
    expect(made.single.hidden, isTrue);
    expect(made.single.job['code'], '<p>a</p>');
    made.single
      ..ready()
      ..report([true, false]);
    await tester.pump();
    expect(results.single!.passed, [true, false]);
    await tester.pump(const Duration(seconds: 20));
    expect(made, hasLength(1), reason: 'no timer is left running');
  });

  testWidgets('old and broken messages are ignored', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    addTearDown(s.dispose);
    final results = start(s);
    await tester.pump();
    made.single
      ..send({
        'run': -1,
        'type': 'report',
        'passed': <bool>[],
        'timedOut': false,
      })
      ..onMessage('halo')
      ..onMessage('[]')
      ..send({'type': 'report', 'passed': 'ya', 'timedOut': false});
    await tester.pump();
    expect(results, isEmpty);
    made.single.report([true]);
    await tester.pump();
    expect(results.single!.allPassed, isTrue);
  });

  testWidgets('the page tells whether it needs the swipes', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    addTearDown(s.dispose);
    start(s);
    await tester.pump();
    made.single.send({'type': 'size', 'scrolls': 'x'});
    expect(made.single.scrolls, isTrue);
    made.single.send({'type': 'size', 'scrolls': false});
    expect(made.single.scrolls, isFalse);
  });

  testWidgets('a new run or dispose replaces the old one', (tester) async {
    FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    final first = start(s);
    await tester.pump();
    final second = start(s);
    await tester.pump();
    expect(first, [null]);
    s.dispose();
    await tester.pump();
    expect(second, [null]);
  });

  testWidgets('dispose right after run is safe', (tester) async {
    FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    final results = start(s);
    s.dispose();
    await tester.pump(const Duration(seconds: 20));
    expect(results, [null]);
  });

  testWidgets('silence after ready is a timeout', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    addTearDown(s.dispose);
    final results = start(s);
    await tester.pump(const Duration(seconds: 8));
    made.single.ready();
    await tester.pump(const Duration(milliseconds: 2900));
    expect(results, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(results.single!.timedOut, isTrue);
    expect(made, hasLength(2), reason: 'the stuck sandbox is replaced');
    expect(made.first.disposed, isTrue);
    expect(s.console.single.text, loopMessage);

    final next = start(s);
    await tester.pump();
    made.last
      ..ready()
      ..report([]);
    await tester.pump();
    expect(next.single!.allPassed, isTrue);
    expect(s.console, isEmpty);
  });

  testWidgets('a sandbox that never starts has failed', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    addTearDown(s.dispose);
    final results = start(s);
    await tester.pump(const Duration(seconds: 11));
    expect(results.single!.failedToLoad, isTrue);
    expect(results.single!.timedOut, isFalse);
    expect(made, hasLength(2));
  });

  testWidgets('console lines notify, ready clears them', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: false);
    addTearDown(s.dispose);
    var changes = 0;
    s.addListener(() => changes++);
    start(s);
    await tester.pump();
    made.single
      ..ready()
      ..log('satu')
      ..log('rusak', isError: true)
      ..report([])
      ..log('terlambat');
    expect([for (final l in s.console) l.text], ['satu', 'rusak', 'terlambat']);
    expect(s.console[1].isError, isTrue);
    expect(changes, greaterThanOrEqualTo(3));
    made.single.ready();
    expect(s.console, isEmpty);
    await tester.pump();
  });

  test('the web page may not load other sites in a frame', () {
    expect(
      File('web/index.html').readAsStringSync(),
      contains(
        '<meta http-equiv="Content-Security-Policy" content="frame-src \'none\'">',
      ),
    );
  });

  testWidgets('a page that keeps reloading is given up on', (tester) async {
    final made = FakeSandbox.install();
    final s = SandboxSession(hidden: true);
    addTearDown(s.dispose);
    final results = start(s);
    await tester.pump();
    for (var i = 0; i < 40 && results.isEmpty; i++) {
      made.first.ready();
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(results.single!.timedOut, isTrue);
  });
}
