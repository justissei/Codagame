import 'dart:convert';

import 'package:kodelima/sandbox/platform_sandbox.dart';
import 'package:kodelima/sandbox/sandbox_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Stands in for the iframe or WebView; tests play the harness's part.
class FakeSandbox implements PlatformSandbox {
  FakeSandbox({required this.hidden, required this.onMessage});

  /// Every session made during a test uses fakes, newest last.
  static List<FakeSandbox> install() {
    // A file cached by an earlier test is tied to that test's fake clock.
    rootBundle.clear();
    final made = <FakeSandbox>[];
    final original = platformSandboxFactory;
    platformSandboxFactory = ({required hidden, required onMessage}) {
      final fake = FakeSandbox(hidden: hidden, onMessage: onMessage);
      made.add(fake);
      return fake;
    };
    addTearDown(() => platformSandboxFactory = original);
    return made;
  }

  final bool hidden;
  final ValueChanged<String> onMessage;
  final documents = <String>[];
  bool disposed = false;

  @override
  bool scrolls = true;

  /// The data of the last loaded document.
  Map<String, Object?> get job {
    final doc = documents.last;
    final start = doc.lastIndexOf('__start(') + '__start('.length;
    return jsonDecode(doc.substring(start, doc.lastIndexOf(')')))
        as Map<String, Object?>;
  }

  void send(Map<String, Object?> message) =>
      onMessage(jsonEncode({'run': job['run'], ...message}));

  void ready() => send({'type': 'ready'});

  void log(String text, {bool isError = false}) => send({
    'type': 'console',
    'level': isError ? 'error' : 'log',
    'text': text,
  });

  void report(List<bool> passed, {bool timedOut = false}) =>
      send({'type': 'report', 'passed': passed, 'timedOut': timedOut});

  @override
  void load(String document) => documents.add(document);

  @override
  Widget get view => const SizedBox.expand(key: ValueKey('fake-sandbox'));

  @override
  void dispose() => disposed = true;
}
