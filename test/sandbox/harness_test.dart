import 'package:codagame/logic/content.dart';
import 'package:codagame/sandbox/sandbox_document.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/chromium.dart';

void main() {
  late Chromium chromium;
  setUpAll(() async => chromium = await Chromium.start());
  tearDownAll(() => chromium.stop());

  Future<ChromiumResult> run(
    String code,
    Map<String, Object?> check, {
    String language = 'html',
    String html = '',
  }) => chromium.run(
    SandboxJob(
      CodeProgram(language: language, code: code, html: html),
      checks: [
        Check(
          kind: check['kind']! as String,
          label: 'Ya',
          message: 'Belum',
          args: {...check}..remove('kind'),
        ),
      ],
    ),
  );

  /// Runs each code with [check] and expects the given verdict.
  Future<void> verdicts(
    Map<String, Object?> check,
    Map<String, bool> codes, {
    String language = 'html',
    String html = '',
  }) async {
    for (final MapEntry(key: code, value: passes) in codes.entries) {
      final r = await run(code, check, language: language, html: html);
      expect(r.report.allPassed, passes, reason: code);
    }
  }

  test('selectorExists', () async {
    await verdicts(
      {'kind': 'selectorExists', 'selector': 'h1'},
      {
        '<h1>A</h1>': true,
        '< h1>A</h1>': false,
        '<H1 >A</H1>': true,
        '': false,
      },
    );
  });

  test('elementCount counts only what the learner wrote', () async {
    await verdicts(
      {'kind': 'elementCount', 'selector': 'p', 'count': 2},
      {'<p>a</p><p>b</p>': true, '<p>a</p>': false},
    );
    await verdicts(
      {'kind': 'elementCount', 'selector': 'script', 'count': 0},
      {'<p>a</p>': true},
    );
  });

  test('textContains ignores case and extra spaces', () async {
    await verdicts(
      {'kind': 'textContains', 'selector': 'p', 'text': 'halo dunia'},
      {
        '<p>Halo\n   Dunia</p>': true,
        '<p>a</p><p>HALO DUNIA!</p>': true,
        '<h1>halo dunia</h1>': false,
      },
    );
  });

  test('attributeEquals ignores quotes and order', () async {
    await verdicts(
      {
        'kind': 'attributeEquals',
        'selector': 'h1',
        'attribute': 'class',
        'value': 'a',
      },
      {
        "<h1 class='a' id=x>Hi</h1>": true,
        '<h1 id="x"  class="a">Hi</h1>': true,
        '<h1 class="b">Hi</h1>': false,
        '<h1>Hi</h1>': false,
      },
    );
  });

  test('computedStyleEquals compares the result', () async {
    Map<String, Object?> color(String value) => {
      'kind': 'computedStyleEquals',
      'selector': 'h1',
      'property': 'color',
      'value': value,
    };
    const html = '<h1>A</h1>';
    await verdicts(
      color('red'),
      {
        'h1 { color: red }': true,
        'h1{color:#f00;}': true,
        'h1 { color: rgb(255, 0, 0) }': true,
        'h1 { color: blue }': false,
        '': false,
      },
      language: 'css',
      html: html,
    );
    await verdicts(
      color('bukanwarna'),
      {'': false},
      language: 'css',
      html: html,
    );
  });

  test('tagsClosed', () async {
    await verdicts(
      {'kind': 'tagsClosed'},
      {
        '<p>Aku</h1>': false,
        '<h1>Halo': false,
        '<p>a</p': false,
        '<b><i>x</b></i>': false,
        '<p>a</p></p>': false,
        '<img src="a>b"><br>': true,
        '<!-- <p> --><p>a</p>': true,
        '<P>a</p>': true,
        '<script>if (1<2) {}</script>': true,
        '<!DOCTYPE html><html><body><p class="a">x</p></body></html>': true,
      },
    );
  });

  test('functionReturns', () async {
    await verdicts(
      {
        'kind': 'functionReturns',
        'name': 'f',
        'args': [2, 3],
        'value': 5,
      },
      {
        'function f(a,b){return a+b}': true,
        'const f=(a,b)=>a+b': true,
        'function f(a,b){return a-b}': false,
        'function f(a,b){a+b}': false,
      },
      language: 'js',
    );
    await verdicts(
      {
        'kind': 'functionReturns',
        'name': 'f',
        'args': <Object?>[],
        'value': {
          'a': 1,
          'b': [1, 2],
        },
      },
      {
        'const f=()=>({b:[1,2],a:1})': true,
        'const f=()=>({b:[2,1],a:1})': false,
        'const f=()=>({b:[1,2],a:1,c:0})': false,
      },
      language: 'js',
    );
    final missing = await run('', {
      'kind': 'functionReturns',
      'name': 'f',
      'args': <Object?>[],
      'value': 1,
    }, language: 'js');
    expect(missing.report.allPassed, isFalse);
    expect(missing.console, isEmpty);
  });

  test('consoleOutputEquals', () async {
    final check = {
      'kind': 'consoleOutputEquals',
      'lines': ['1', 'halo', '[1,2]'],
    };
    await verdicts(check, {
      "console.log(1); console.log('halo'); console.log([1,2])": true,
      "console.log(1); console.log(' halo '); console.log([1, 2])": true,
      "console.log(1); console.log('halo')": false,
    }, language: 'js');
    final r = await run(
      "console.log('a', 1, {b: 2}); console.log(NaN, undefined, null)",
      check,
      language: 'js',
    );
    expect(r.texts, ['a 1 {"b":2}', 'NaN undefined null']);
  });

  test('noErrors, and errors reach the console', () async {
    const check = {'kind': 'noErrors'};
    final ok = await run('let a = 1', check, language: 'js');
    expect(ok.report.allPassed, isTrue);
    for (final (code, text) in [
      ('let = = 1', 'SyntaxError'),
      ('const x = undefined; x.y', 'TypeError'),
      ('tambah()', 'ReferenceError: tambah is not defined'),
    ]) {
      final r = await run(code, check, language: 'js');
      expect(r.report.allPassed, isFalse, reason: code);
      expect(r.console.single.isError, isTrue, reason: code);
      expect(r.console.single.text, startsWith(text));
    }
  });

  test('js runs after its page, and </script> in a string is safe', () async {
    await verdicts(
      {'kind': 'textContains', 'selector': 'p', 'text': '</script>'},
      {"document.querySelector('p').textContent = '</script>'": true},
      language: 'js',
      html: '<p>a</p>',
    );
  });

  test('dialogs go to the console', () async {
    final r = await run(
      "alert('Hai'); console.log(confirm('?'), prompt('?'))",
      {'kind': 'noErrors'},
      language: 'js',
    );
    expect(r.texts, ['Hai', 'false null']);
  });

  test('nothing in the sandbox reaches the network', () async {
    final hit = '${chromium.url}hit';
    final before = chromium.hits;
    for (final code in [
      "<script>fetch('$hit').catch(() => {})</script>",
      '<img src="$hit"><link rel="stylesheet" href="$hit">',
      '<iframe src="$hit"></iframe>',
      '<a id="a" href="$hit">x</a><script>a.click()</script>',
      '<form id="f" action="$hit"></form><script>f.submit()</script>',
      "<script>setTimeout(() => { location = '$hit' }, 50)</script>",
      '<meta http-equiv="refresh" content="0;url=$hit">',
      "<script>window.open('$hit')</script>",
    ]) {
      await chromium.run(
        SandboxJob(CodeProgram(language: 'html', code: code)),
        linger: const Duration(milliseconds: 400),
      );
      expect(chromium.hits, before, reason: code);
    }
    await chromium.hitFromHost();
    expect(chromium.hits, before + 1, reason: 'the counter itself works');
  });
}
