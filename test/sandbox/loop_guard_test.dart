import 'package:kodelima/logic/content.dart';
import 'package:kodelima/sandbox/sandbox_document.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/chromium.dart';

void main() {
  late Chromium chromium;
  setUpAll(() async => chromium = await Chromium.start());
  tearDownAll(() => chromium.stop());

  Future<ChromiumResult> run(
    String code, {
    String language = 'js',
    Duration linger = Duration.zero,
  }) => chromium.run(
    SandboxJob(CodeProgram(language: language, code: code), limitMs: 150),
    linger: linger,
  );

  test('endless loops are stopped, and the next run works', () async {
    for (final code in [
      'while(true){}',
      'while(true);',
      'while (true) // terus\n  ;',
      'for(;;){}',
      'for(let i=0;;i++);',
      'for (let i = 0; i < 10; i--) {}',
      'do{}while(true)',
      'do ; while (true)',
      'const a=[1];for(const x of a)a.push(x)',
      'while(true){try{while(true){}}catch(e){}}',
      'const f = () => { while (true) {} }; f()',
      'async function f() { while (true) await null } f()',
      'x: while (true) { for (;;) continue x }',
      r'`${(() => { while (true) {} })()}`',
      r'''if (0) /['"]/.test(1); while (true) {}''',
    ]) {
      final r = await run(code);
      expect(r.report.timedOut, isTrue, reason: code);
      expect(r.report.allPassed, isFalse, reason: code);
      expect(r.texts, [loopMessage], reason: code);
      expect(r.console.single.isError, isTrue);
    }
    final next = await run("console.log('ok')");
    expect(next.report.timedOut, isFalse);
    expect(next.texts, ['ok']);
  });

  test('loops inside an HTML page are stopped', () async {
    for (final code in [
      '<p>a</p><script>while(true){}</script>',
      '<SCRIPT type="text/javascript">for(;;);</SCRIPT>',
    ]) {
      final r = await run(code, language: 'html');
      expect(r.report.timedOut, isTrue, reason: code);
    }
  });

  test('a loop that starts later is stopped too', () async {
    for (final code in [
      '<script>setTimeout(() => { while (true) {} }, 60)</script>',
      '<b id="b" onclick="while(true){}">x</b>'
          '<script>setTimeout(() => b.click(), 60)</script>',
      // These run before the page is done, or on an element made later.
      '<b id="b" onclick="while(true){}">x</b><script>b.click()</script>',
      '<img src="data:," onerror="while(true){}">',
      '<img src="data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///'
          'yH5BAEAAAAALAAAAAABAAEAAAIBRAA7" '
          'onload="while(true){}">',
      '<b id="b"></b><script>onload = () => setTimeout(() => {'
          "b.innerHTML = '<i onclick=\"while(true){}\">x</i>';"
          'b.firstChild.click() }, 60)</script>',
    ]) {
      final r = await run(
        code,
        language: 'html',
        linger: const Duration(milliseconds: 600),
      );
      expect(r.texts, [loopMessage], reason: code);
    }
  });

  test('the guard leaves handlers set by a script alone', () async {
    const clicks =
        '<script>const mulai = () => { console.log("mulai"); '
        'b.onclick = berhenti };'
        'const berhenti = () => { console.log("berhenti"); b.onclick = mulai };'
        'setTimeout(() => { b.click(); b.click(); b.click() }, 60)</script>';
    for (final (code, lines) in [
      ('<b id="b" onclick="mulai()">x</b>$clicks', 'mulai berhenti mulai'),
      (
        '<b id="b" onclick="console.log(1); this.onclick = null">x</b>'
            '<script>setTimeout(() => { b.click(); b.click() }, 60)</script>',
        '1',
      ),
      // Blocked like every image from the network, the spare one too.
      (
        '<img src="foto.png" '
            '''onerror="this.onerror=null; this.src='cadangan.png'">'''
            '<script>onload = () => console.log("selesai")</script>',
        'selesai',
      ),
      (
        '<b id="b">x</b><script>var attributes = { a: 1 };'
            'setTimeout(() => { b.click(); console.log("ok") }, 60)</script>',
        'ok',
      ),
    ]) {
      final r = await run(
        code,
        language: 'html',
        linger: const Duration(milliseconds: 300),
      );
      expect(r.texts.join(' '), lines, reason: code);
      expect(r.report.timedOut, isFalse, reason: code);
    }
  });

  test('normal code gives its normal result', () async {
    for (final MapEntry(key: code, value: output) in {
      'let s=0; for(let i=0;i<3;i++) for(let j=0;j<3;j++){ '
          'if(j===2) break; s+=j } console.log(s)': [
        '3',
      ],
      'a: for(let i=0;i<3;i++){ for(;;){ if(i===1) break a; continue a } } '
          "console.log('x')": [
        'x',
      ],
      'for(const [a,b] of Object.entries({x:1})) console.log(a,b)': ['x 1'],
      'for (const k in {a:1}) console.log(k)': ['a'],
      'var of = [1, 2]; for (var x of of) console.log(x)': ['1', '2'],
      "console.log('while(true)', \"for(;;)\") // while(true)": [
        'while(true) for(;;)',
      ],
      r'''/* for(;;) */ console.log(`while(1) ${[1,2].map(x=>{
        for(const y of [x]) return y})}`)''': [
        'while(1) 1,2',
      ],
      r'''console.log(/while(\/)['(]/.test("while/'"))''': ['true'],
      'const o={while:1,for:2}; console.log(o.while + o.for, o?.for)': ['3 2'],
      'const f=[]; for(let i=0;i<2;i++) f.push(()=>i); '
          'console.log(f.map(g=>g()))': [
        '[0,1]',
      ],
      'let i=0; do i++; while(i<3) console.log(i)': ['3'],
      'let n=8, t=0; while (n /= 2, n > 1) t++; console.log(t)': ['2'],
      'let i = 4; const h = i++ / 2; console.log(h / 2, i) // "/"': ['1 5'],
      'let i=0; while (i < 2 // batas\n) i++; console.log(i)': ['2'],
      'for (let i = 0, a = [1, 2]; i < a.length; i++) console.log(a[i])': [
        '1',
        '2',
      ],
    }.entries) {
      final r = await run(code);
      expect(r.texts, output, reason: code);
      expect(r.report.timedOut, isFalse, reason: code);
    }
  });

  test('console stops at 200 lines', () async {
    final r = await run('for (let i = 0; i < 5000; i++) console.log(i)');
    expect(r.console, hasLength(201));
    expect(r.texts[199], '199');
    expect(r.texts.last, 'Sisanya tidak ditampilkan, terlalu banyak baris.');
  });

  test('a loop with a slow body stops soon after the limit', () async {
    final r = await run(
      'let n = 0; setTimeout(() => console.log(n));'
      'const big = Array.from({ length: 1e5 }, Math.random);'
      'while (true) { n++; big.slice().sort() }',
      linger: const Duration(milliseconds: 300),
    );
    expect(r.report.timedOut, isTrue);
    expect(int.parse(r.texts.last), lessThan(20));
  });

  test('a loop full of errors still names the loop', () async {
    final r = await run("while (true) console.error('a')");
    expect(r.texts.last, loopMessage);
  });

  test('errors are shown even after too many lines', () async {
    final loop = await run("while (true) console.log('a')");
    expect(loop.texts, hasLength(202));
    expect(loop.texts.last, loopMessage);

    final broken = await run(
      'for (let i = 0; i < 500; i++) console.log(i)\nx.y',
    );
    expect(broken.texts, hasLength(202));
    expect(broken.texts.last, contains('x is not defined'));

    final many = await run('for (let i = 0; i < 900; i++) console.error(i)');
    expect(many.texts.length, lessThanOrEqualTo(201));
  });

  test('looping over something else names what the learner wrote', () async {
    expect((await run('for (const x of 5) {}')).texts, [
      'TypeError: 5 is not iterable',
    ]);
    expect((await run('let a; for (const x of a) {}')).texts, [
      'TypeError: undefined is not iterable',
    ]);
  });
}
