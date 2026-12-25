import 'package:kodelima/logic/content.dart';
import 'package:kodelima/sandbox/sandbox_document.dart';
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

  test('textNotEmpty wants text in every element it finds', () async {
    await verdicts(
      {'kind': 'textNotEmpty', 'selector': 'p'},
      {
        '<p>a</p><p><b>b</b></p>': true,
        '<p>a</p><p> \n </p>': false,
        '<p><img></p><p>a</p>': true,
        '<p><img></p>': false,
        '<p></p>': false,
        '<h1>a</h1>': false,
      },
    );
  });

  test('headHasNoContent finds page content in the head', () async {
    String page(String head) =>
        '<html><head>$head</head><body><h1>a</h1></body></html>';
    await verdicts(
      {'kind': 'headHasNoContent'},
      {
        page('<title>a</title><meta charset="utf-8"><!-- <p>b</p> -->'): true,
        page('<style>p { color: red; }</style>'): true,
        page('<title>a</title><p>b</p>'): false,
        page('halo'): false,
        '<header>a</header>': true,
      },
    );
  });

  test('outputWith runs the code again with another start value', () async {
    await verdicts(
      {
        'kind': 'outputWith',
        'name': 'nama',
        'value': 'Sari',
        'lines': ['Hai Sari'],
      },
      {
        'const nama = "Budi";\nconsole.log("Hai " + nama);': true,
        "let nama='Budi'\nconsole.log(`Hai \${nama}`) // selesai": true,
        'const nama = "Budi";\nconsole.log("Hai Budi");': false,
        'console.log("Hai Sari");': false,
        'const nama = "Budi";\nconsole.log("Hai " + nam);': false,
        'const nama = "Budi";\nwhile (nama) {}': false,
      },
      language: 'js',
    );
    await verdicts(
      {
        'kind': 'outputWith',
        'name': 'isi',
        'value': ['a;b', r'$&'],
        'lines': ['a;b', r'$&'],
      },
      {
        'const isi = [\n  "x",\n  "y",\n];\nfor (const i of isi) {\n'
                '  console.log(i);\n}':
            true,
      },
      language: 'js',
    );
  });

  test('outputWith leaves the console and the errors alone', () async {
    final r = await chromium.run(
      const SandboxJob(
        CodeProgram(
          language: 'js',
          code: 'const a = 1;\nconsole.log(a);\nif (a > 1) x();',
        ),
        checks: [
          Check(
            kind: 'outputWith',
            label: 'Ya',
            message: 'Belum',
            args: {
              'name': 'a',
              'value': 2,
              'lines': ['2'],
            },
          ),
          Check(
            kind: 'consoleOutputEquals',
            label: 'Ya',
            message: 'Belum',
            args: {
              'lines': ['1'],
            },
          ),
          Check(kind: 'noErrors', label: 'Ya', message: 'Belum'),
        ],
      ),
    );
    expect(r.report.passed, [true, true, true]);
    expect(r.texts, ['1']);
  });

  test('computedStyleNot wants another value than the given one', () async {
    await verdicts(
      {
        'kind': 'computedStyleNot',
        'selector': 'p',
        'property': 'color',
        'value': 'black',
      },
      {'p { color: red }': true, 'p { color: #000 }': false, '': false},
      language: 'css',
      html: '<p>a</p>',
    );
  });

  test('a check can type and tap before it looks', () async {
    const read = '''
const box = document.querySelector('input');
document.querySelector('button').addEventListener('click', function () {
  document.querySelector('p').textContent = box.value;
});''';
    await verdicts(
      {
        'kind': 'textContains',
        'selector': 'p',
        'text': 'Bogor',
        'act': [
          {'selector': 'input', 'text': 'Bogor'},
          {'selector': 'button'},
        ],
      },
      {read: true, '': false},
      language: 'js',
      html: '<input><button>Kirim</button><p></p>',
    );
  });

  test('a check that taps something missing fails', () async {
    await verdicts(
      {
        'kind': 'noErrors',
        'act': [
          {'selector': '#none'},
        ],
      },
      {'<p>a</p>': false},
    );
  });

  test('elementCount with min takes that many or more', () async {
    await verdicts(
      {'kind': 'elementCount', 'selector': 'li', 'min': 2},
      {
        '<li>a</li>': false,
        '<li>a</li><li>b</li>': true,
        '<li>a</li><li>b</li><li>c</li>': true,
      },
    );
  });

  test(
    'a built-in picture shows, and keeps the name the learner wrote',
    () async {
      await verdicts(
        {
          'kind': 'attributeEquals',
          'selector': 'img',
          'attribute': 'src',
          'value': 'kucing.svg',
        },
        {
          '<img src=kucing.svg>': true,
          '<img src="kopi.svg">': false,
          '<img src="kucing.png">': false,
        },
      );
      // Its own size tells that the picture was loaded.
      for (final (name, width) in [
        ('kucing.svg', '200'),
        ('kopi.svg', '200'),
        ('profil.svg', '200'),
        ('lain.svg', '0'),
        ('toString', '0'),
      ]) {
        final result = await run(
          '<img src="$name"><script>onload = () => '
          "console.log(document.querySelector('img').naturalWidth)</script>",
          {'kind': 'noErrors'},
        );
        expect(result.console.single.text, width, reason: name);
      }
    },
  );

  test('a picture put in by a script shows too', () async {
    final result = await run(
      "const i = document.querySelector('img');"
      "i.onload = () => console.log(i.naturalWidth); i.src = 'kopi.svg';",
      {'kind': 'noErrors'},
      language: 'js',
      html: '<img src="kucing.svg">',
    );
    expect(result.console.last.text, '200');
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

  test('computedStyleEquals does not disturb the layout', () async {
    const width = {
      'kind': 'computedStyleEquals',
      'selector': '.kartu',
      'property': 'width',
    };
    const cards = '<div class="kartu">a</div>';
    await verdicts(
      {...width, 'value': '200px'},
      {
        '<style>.baris{display:flex;width:300px} .kartu{width:200px}</style>'
                '<div class="baris">$cards</div>':
            true,
        '<style>.kartu{width:200px;transition:width 1s}</style>$cards': true,
        '<style>.kartu{width:210px;transition:width 1s}</style>$cards': false,
        '<div class="kartu" style="width:200px !important">a</div>': true,
      },
    );
    await verdicts(
      {...width, 'value': '100px'},
      {
        '<style>.baris{display:flex;width:360px} .kartu{width:100px}</style>'
                '<div class="baris">$cards$cards$cards</div>':
            true,
      },
    );
    await verdicts(
      {
        'kind': 'computedStyleEquals',
        'selector': ':root',
        'property': 'color',
        'value': 'red',
      },
      {
        '<style>:root{color:#f00}</style>': true,
        '<style>:root{color:blue}</style>': false,
      },
    );
    final kept = await chromium.run(
      const SandboxJob(
        CodeProgram(
          language: 'html',
          code:
              '<p style="color: red">a</p><script>setTimeout(() => '
              "console.log(document.querySelector('p').outerHTML), 200)"
              '</script>',
        ),
        checks: [
          Check(
            kind: 'computedStyleEquals',
            label: 'Ya',
            message: 'Belum',
            args: {'selector': 'p', 'property': 'color', 'value': 'red'},
          ),
        ],
      ),
      linger: const Duration(milliseconds: 500),
    );
    expect(kept.texts, ['<p style="color: red">a</p>']);
  });

  test('computedStyleEquals reads transitions, and past them', () async {
    const css = '<style>p{transition:color 1s}</style><p>a</p>';
    for (final (property, value, passes) in [
      ('transition', 'color 1s', true),
      ('transition-duration', '1s', true),
      ('transition', 'none', false),
    ]) {
      await verdicts(
        {
          'kind': 'computedStyleEquals',
          'selector': 'p',
          'property': property,
          'value': value,
        },
        {css: passes},
      );
    }

    // A failed check must not start a transition the next one runs into.
    Check size(String selector, String value) => Check(
      kind: 'computedStyleEquals',
      label: 'Ya',
      message: 'Belum',
      args: {'selector': selector, 'property': 'font-size', 'value': value},
    );
    final r = await chromium.run(
      SandboxJob(
        const CodeProgram(
          language: 'html',
          code:
              '<style>a{font-size:20px;transition:all .3s}</style>'
              '<a><span>x</span></a>',
        ),
        checks: [size('a', '40px'), size('span', '20px')],
      ),
    );
    expect(r.report.passed, [false, true]);
  });

  test('links to a part of the page scroll there', () async {
    for (final (href, id, goes) in [
      ('#tentang%20saya', 'tentang saya', true),
      ('#100%', '100%', true),
      ('#', 'b', false),
      ('#top', 'b', false),
    ]) {
      final r = await chromium.run(
        SandboxJob(
          CodeProgram(
            language: 'html',
            code:
                '<a id="a" href="$href">x</a><div style="height:3000px"></div>'
                '<p id="$id">y</p><script>setTimeout(() => {'
                'scrollTo(0, 100); a.click();'
                'console.log(scrollY === 0, scrollY > 100) }, 50)</script>',
          ),
        ),
        linger: const Duration(milliseconds: 300),
      );
      expect(r.texts, ['${!goes} $goes'], reason: href);
    }
  });

  test('links keep the scroll margin and scroll inner boxes', () async {
    for (final (style, position) in [
      ('#b{scroll-margin-top:80px}', 80),
      ('html,body{height:100%;margin:0}main{height:100%;overflow:auto}', 0),
    ]) {
      final r = await chromium.run(
        SandboxJob(
          CodeProgram(
            language: 'html',
            code:
                '<style>$style</style><main><a id="a" href="#b">x</a>'
                '<div style="height:3000px"></div><div id="b">y</div>'
                '<div style="height:3000px"></div></main>'
                '<script>setTimeout(() => { a.click(); console.log('
                'Math.round(b.getBoundingClientRect().top)) }, 50)</script>',
          ),
        ),
        linger: const Duration(milliseconds: 300),
      );
      expect(r.texts, ['$position'], reason: style);
    }
  });

  test('a page tells when it gets larger than its box', () async {
    for (final (code, sizes) in [
      ('<p>a</p>', [false]),
      ('<p style="height: 900px">a</p>', [true]),
      ('<p style="width: 3000px">a</p>', [true]),
      (
        '<p id="p">a</p><script>'
            'setTimeout(() => (p.style.height = "900px"), 200)</script>',
        [false, true],
      ),
    ]) {
      final r = await chromium.run(
        SandboxJob(CodeProgram(language: 'html', code: code)),
        linger: const Duration(milliseconds: 600),
      );
      expect(r.sizes, sizes, reason: code);
    }
  });

  test('a link the learner handles does not scroll', () async {
    final r = await chromium.run(
      const SandboxJob(
        CodeProgram(
          language: 'html',
          code:
              '<a id="a" href="#b">x</a><div style="height:3000px"></div>'
              '<p id="b">y</p><script>'
              'a.addEventListener("click", (e) => e.preventDefault());'
              'setTimeout(() => { a.click(); console.log(scrollY) }, 50)'
              '</script>',
        ),
      ),
      linger: const Duration(milliseconds: 300),
    );
    expect(r.texts, ['0']);
  });

  test('a link inside the page keeps the page alive', () async {
    for (final href in ['#', '#b', '#tidak-ada', 'https://example.com']) {
      final r = await chromium.run(
        SandboxJob(
          CodeProgram(
            language: 'html',
            code:
                '<a id="a" href="$href">x</a><div style="height:3000px"></div>'
                '<p id="b">y</p><script>setTimeout(() => a.click(), 50);'
                "setTimeout(() => console.log('hidup', scrollY > 0), 400)"
                '</script>',
          ),
        ),
        linger: const Duration(milliseconds: 800),
      );
      expect(r.texts, ['hidup ${href == '#b'}'], reason: href);
    }
  });

  test('no peer connections, which the CSP would not stop', () async {
    final r = await chromium.run(
      const SandboxJob(
        CodeProgram(
          language: 'js',
          code:
              'console.log(typeof RTCPeerConnection, '
              'typeof webkitRTCPeerConnection)',
        ),
      ),
    );
    expect(r.texts, ['undefined undefined']);
  });
}
