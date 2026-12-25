// Runs the learner's page inside the sandbox and reports back. Web and
// Android load this same file, so a check gives the same verdict on both.
(function () {
  'use strict';

  // Kept before the learner's code can replace them.
  const stringify = JSON.stringify;
  const later = window.setTimeout.bind(window);
  const host = window.parent;
  const native = window.Sandbox;

  const now = performance.now.bind(performance);

  const MAX_LINES = 200;
  const LOOP = 'Kodemu kelamaan jalan, mungkin ada loop yang nggak berhenti';

  let run = 0;
  let quiet = false;
  /// Collects what a second run prints, away from the learner's console.
  let captured = null;
  const printed = { log: 0, error: 0 };
  const lines = [];
  const errors = [];

  function send(message) {
    message.run = run;
    const text = stringify(message);
    if (native) native.postMessage(text);
    else host.postMessage(text, '*');
  }

  function print(level, text) {
    if (quiet) return;
    // Counted apart, so an error still shows after too many logs.
    printed[level]++;
    if (printed[level] > MAX_LINES) {
      if (printed[level] !== MAX_LINES + 1) return;
      level = 'log';
      text = 'Sisanya tidak ditampilkan, terlalu banyak baris.';
    }
    send({ type: 'console', level: level, text: text });
  }

  function fail(text) {
    errors.push(text);
    print('error', text);
  }

  function show(value) {
    if (value instanceof Error) return value.name + ': ' + value.message;
    if (value instanceof Element) return value.outerHTML;
    if (typeof value === 'object' && value !== null) {
      try {
        return stringify(value);
      } catch (e) {
        return String(value);
      }
    }
    return String(value);
  }

  function takeOverConsole() {
    const log = (level) => (...values) => {
      const text = values.map(show).join(' ');
      if (captured) return void captured.push(text);
      if (!quiet && lines.length <= MAX_LINES) lines.push(text);
      print(level, text);
    };
    console.log = console.info = console.debug = console.warn = log('log');
    console.error = log('error');
    // Native dialogs differ per platform, so they all go to the console.
    window.alert = (text) => print('log', show(text === undefined ? '' : text));
    window.confirm = () => false;
    window.prompt = () => null;
    window.open = () => null;
    // The page's CSP does not cover these connections.
    delete window.RTCPeerConnection;
    delete window.webkitRTCPeerConnection;
  }

  /// Not scrollIntoView, which would also scroll the app around the preview.
  function scrollToId(id) {
    let target = document.getElementById(id);
    try {
      target ??= document.getElementById(decodeURIComponent(id));
    } catch (e) {
      // A lone % is no code for a character.
    }
    if (!target) {
      if (id === '' || id === 'top') scrollTo(0, 0);
      return;
    }
    const margin = parseFloat(getComputedStyle(target).scrollMarginTop) || 0;
    const top = (e) => e.getBoundingClientRect().top;
    for (let box = target.parentElement; box; box = box.parentElement) {
      box.scrollBy(0, top(target) - top(box) - margin);
    }
    scrollBy(0, top(target) - margin);
  }

  function watchErrors() {
    window.addEventListener('error', (e) => {
      if (e.error === loopError || !e.message) return;
      fail(e.message.replace(/^Uncaught /, ''));
    });
    window.addEventListener('unhandledrejection', (e) => {
      if (e.reason !== loopError) fail(show(e.reason));
    });
    // Even a # link would load another address here, and the blocked load
    // would replace the preview with a browser error.
    window.addEventListener('click', (e) => {
      const link = e.target instanceof Element && e.target.closest('a[href]');
      if (!link || e.defaultPrevented) return;
      e.preventDefault();
      const href = link.getAttribute('href');
      if (href.startsWith('#')) scrollToId(href.slice(1));
    });
    window.addEventListener('submit', (e) => e.preventDefault());
  }

  /// Tells the app when the page starts or stops being larger than its box, so
  /// that swiping over a small page still scrolls the lesson around it.
  /// shortcut: a scrolling box inside a small page is not counted; look at the
  /// touched element if learners make those.
  function watchSize() {
    let last;
    const look = () => {
      const page = document.documentElement;
      const scrolls =
        page.scrollHeight > innerHeight || page.scrollWidth > innerWidth;
      if (scrolls !== last) send({ type: 'size', scrolls: scrolls });
      last = scrolls;
    };
    new ResizeObserver(look).observe(document.documentElement);
    window.addEventListener('resize', look);
    look();
  }

  // ---- Loop guard ----
  //
  // An endless loop can freeze the whole app in some browsers, so no timer
  // outside can stop it. Every loop condition gets a time check instead.

  const loopError = new Error(LOOP);
  let limitMs = 0;
  let started = 0;
  let stopped = false;
  let ticks = 0;
  let lastRead = 0;
  let slow = false;
  let timedOut = false;

  /// Reading the clock costs more than a short loop body, so a fast loop reads
  /// it every 32nd time. The first rounds always do: a list that doubles each
  /// round fills the memory within 32.
  function late() {
    if (++ticks > 100 && !slow && ticks % 32 !== 0) return false;
    const time = now();
    slow = time - lastRead > 5;
    lastRead = time;
    return time - started > limitMs;
  }

  /// Throws once the current task has run past the limit. The timeout can
  /// only fire after the task has ended, so it marks where the next one starts.
  function tick() {
    if (!started) {
      started = lastRead = now();
      ticks = 0;
      stopped = false;
      later(() => (started = 0), 0);
    } else if (stopped || late()) {
      if (!stopped) {
        stopped = timedOut = true;
        errors.push(LOOP);
        // Not through print: it must show even after too many errors.
        if (!quiet) send({ type: 'console', level: 'error', text: LOOP });
      }
      throw loopError;
    }
    return true;
  }

  function* ticking(items) {
    for (const item of items) {
      tick();
      yield item;
    }
  }

  function each(items) {
    // The browser's own message would name `__each`.
    if (typeof items?.[Symbol.iterator] !== 'function') {
      throw new TypeError(show(items) + ' is not iterable');
    }
    return ticking(items);
  }

  const CLOSE = { '(': ')', '[': ']', '{': '}' };
  const WORD = /[\w$\u0080-\uffff]/;
  // After these a slash starts a regular expression, not a division.
  const BEFORE_REGEX =
    /^(|[^\w$)\]}]|return|typeof|case|in|of|do|else|void|delete|throw|new|await|yield)$/;

  /// Adds the time check to every loop in [source].
  function guard(source) {
    /// First index at or after [i] that is not a space or comment.
    function skipSpace(i) {
      const m = /^(?:\s|\/\/.*|\/\*[\s\S]*?\*\/)*/.exec(source.slice(i));
      return i + m[0].length;
    }

    /// Copies from [i] to the matching [close], and notes where the top level
    /// has semicolons and the `of` of a for loop.
    function scan(i, close) {
      let text = '';
      let before = '';
      const semicolons = [];
      let of = -1;
      const copyTo = (end) => {
        text += source.slice(i, end);
        i = end;
      };
      const copyMatch = (pattern) => {
        const m = pattern.exec(source.slice(i));
        copyTo(m ? i + m[0].length : i + 1);
      };

      while (i < source.length && source[i] !== close) {
        const c = source[i];
        const space = skipSpace(i);
        if (space > i) {
          copyTo(space);
        } else if (c === '"' || c === "'") {
          copyMatch(/^(["'])(?:\\[\s\S]|(?!\1)[^\\\n])*\1?/);
          before = 'x';
        } else if (c === '`') {
          copyTo(i + 1);
          while (i < source.length && source[i] !== '`') {
            if (source[i] === '\\') copyTo(i + 2);
            else if (source.startsWith('${', i)) {
              const inner = scan(i + 2, '}');
              text += '${' + inner.text;
              i = inner.end;
            } else copyTo(i + 1);
          }
          copyTo(i + 1);
          before = 'x';
        } else if (c === '/' && BEFORE_REGEX.test(before)) {
          copyMatch(/^\/(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^\/\\\[\n])+\/\w*/);
          before = 'x';
        } else if (WORD.test(c)) {
          let end = i;
          while (end < source.length && WORD.test(source[end])) end++;
          const word = source.slice(i, end);
          const paren = skipSpace(end);
          const loops = word === 'while' || word === 'for';
          if (loops && before !== '.' && source[paren] === '(') {
            const inner = scan(paren + 1, ')');
            text += word + '(' + guardHead(word, inner) + ')';
            i = inner.end + 1;
            before = '';
            continue;
          }
          const declares = /^(|const|let|var)$/.test(before);
          if (word === 'of' && of < 0 && !declares) of = text.length;
          copyTo(end);
          before = before === '.' ? 'x' : word;
        } else if (CLOSE[c]) {
          const inner = scan(i + 1, CLOSE[c]);
          text += c + inner.text;
          i = inner.end;
          // After `if (...)` a statement starts, so a slash is a regex.
          before = c === '(' && before === 'if' ? '' : CLOSE[c];
          copyTo(i + 1);
        } else {
          if (c === ';') semicolons.push(text.length);
          const twice = (c === '+' || c === '-') && source[i + 1] === c;
          copyTo(i + (twice ? 2 : 1));
          // `i++ / 2` divides, so a postfix keeps the value before it.
          if (!twice || BEFORE_REGEX.test(before)) before = c;
        }
      }
      return { text: text, end: i, semicolons: semicolons, of: of };
    }

    // The line breaks end a possible comment before the closing bracket.
    function guardHead(word, head) {
      const text = head.text;
      if (word === 'while') return '__tick()&&(' + text + '\n)';
      if (head.semicolons.length === 2) {
        const [a, b] = head.semicolons;
        const condition = text.slice(a + 1, b);
        return (
          text.slice(0, a + 1) +
          '__tick()&&(' + (condition.trim() ? condition : 'true') + '\n)' +
          text.slice(b)
        );
      }
      if (head.of >= 0) {
        const items = text.slice(head.of + 2);
        return text.slice(0, head.of) + 'of __each(' + items + '\n)';
      }
      return text;
    }

    return scan(0, null).text;
  }

  function guardPage(html) {
    return html.replace(
      /(<script\b(?:"[^"]*"|'[^']*'|[^'">])*>)([\s\S]*?)(?=<\/script|$)/gi,
      (_, tag, code) => tag + guard(code),
    );
  }

  function guardAttributes(elements) {
    for (const element of elements) {
      for (const name of element.getAttributeNames?.() ?? []) {
        if (!name.startsWith('on')) continue;
        const value = element.getAttribute(name);
        if (/__(tick|each)\(/.test(value)) continue;
        const guarded = guard(value);
        // Setting it again would undo a handler that a script has put there.
        if (guarded !== value) element.setAttribute(name, guarded);
      }
    }
  }

  /// Guards an `on...` attribute just before it runs, also on elements made by
  /// a script or used before the page is done.
  /// shortcut: a direct `b.onclick()` and a click on an element that is not in
  /// the page can still run unguarded; rewrite the attributes in guardPage if
  /// learners run into it.
  function guardHandlers() {
    const before = (e) => guardAttributes(e.composedPath());
    for (const name in window) {
      if (!name.startsWith('on')) continue;
      window.addEventListener(name.slice(2), before, {
        capture: true,
        passive: true,
      });
    }
    // The load event of an image never reaches the window.
    document.addEventListener('load', before, true);
    window.addEventListener('DOMContentLoaded', () =>
      guardAttributes(document.querySelectorAll('*')),
    );
  }

  // ---- Pictures ----
  //
  // The sandbox has no network, so these file names stand for built-in ones.

  const svg = (body) =>
    'data:image/svg+xml,' +
    encodeURIComponent(
      '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="150" ' +
        'viewBox="0 0 200 150">' + body + '</svg>',
    );
  const PICTURES = {
    'kucing.svg': svg(
      '<rect width="200" height="150" fill="#dce1d7"/>' +
        '<path d="M140 125q45-5 32-50" fill="none" stroke="#c96f2e" stroke-width="12" stroke-linecap="round"/>' +
        '<ellipse cx="100" cy="112" rx="46" ry="34" fill="#e08a45"/>' +
        '<path d="M66 58V20l28 18zM134 58V20l-28 18z" fill="#c96f2e"/>' +
        '<circle cx="100" cy="62" r="37" fill="#e08a45"/>' +
        '<circle cx="86" cy="58" r="5" fill="#26332d"/><circle cx="114" cy="58" r="5" fill="#26332d"/>' +
        '<path d="M95 70h10l-5 6z" fill="#26332d"/>' +
        '<path d="M100 76q-6 8-13 3M100 76q6 8 13 3M74 70l-22-4M74 76l-21 5M126 70l22-4M126 76l21 5" fill="none" stroke="#26332d" stroke-width="2"/>' +
        '<path d="M84 142v-14M116 142v-14" stroke="#c96f2e" stroke-width="4" stroke-linecap="round"/>',
    ),
    'kopi.svg': svg(
      '<rect width="200" height="150" fill="#ead9b8"/>' +
        '<path d="M82 42q-10-10 0-20t0-16M104 42q-10-10 0-20t0-16" fill="none" stroke="#a88f68" stroke-width="4" stroke-linecap="round"/>' +
        '<path d="M130 66h14a16 16 0 0 1 0 34h-18" fill="none" stroke="#f6f7f2" stroke-width="9"/>' +
        '<path d="M52 54h82v42a26 26 0 0 1-26 26H78a26 26 0 0 1-26-26z" fill="#f6f7f2"/>' +
        '<ellipse cx="93" cy="56" rx="41" ry="8" fill="#5a3824"/>' +
        '<rect x="38" y="126" width="110" height="8" rx="4" fill="#9e553c"/>',
    ),
    'profil.svg': svg(
      '<rect width="200" height="150" fill="#c9ddd0"/>' +
        '<path d="M50 150a50 42 0 0 1 100 0z" fill="#3d6b4a"/>' +
        '<circle cx="100" cy="66" r="34" fill="#d9a27c"/>' +
        '<path d="M65 64a35 35 0 0 1 70 0q-18-6-26-20-14 18-44 20z" fill="#26332d"/>' +
        '<circle cx="88" cy="70" r="4" fill="#26332d"/><circle cx="112" cy="70" r="4" fill="#26332d"/>' +
        '<path d="M88 83q12 10 24 0" fill="none" stroke="#26332d" stroke-width="3" stroke-linecap="round"/>',
    ),
  };
  const named = new WeakMap();

  function usePicture(img) {
    const name = img.getAttribute('src');
    if (name === null || !Object.hasOwn(PICTURES, name)) return;
    named.set(img, name);
    img.setAttribute('src', PICTURES[name]);
  }

  function watchPictures() {
    new MutationObserver((changes) => {
      for (const { type, target, addedNodes } of changes) {
        if (type === 'attributes') {
          if (target.tagName === 'IMG') usePicture(target);
          continue;
        }
        for (const node of addedNodes) {
          if (node.tagName === 'IMG') usePicture(node);
          else node.querySelectorAll?.('img').forEach(usePicture);
        }
      }
    }).observe(document, {
      childList: true,
      subtree: true,
      attributeFilter: ['src'],
    });
  }

  /// The attribute as the learner wrote it.
  function attribute(element, name) {
    const value = element.getAttribute(name);
    const picture = named.get(element);
    return name === 'src' && picture && value === PICTURES[picture]
      ? picture
      : value;
  }

  // ---- Checks ----

  const VOID =
    /^(area|base|br|col|embed|hr|img|input|link|meta|source|track|wbr)$/;
  const RAW = /^(script|style|textarea|title)$/;

  /// Whether every tag has its own closing tag. The browser repairs broken
  /// HTML, so this reads the source.
  function tagsClosed(source) {
    const open = [];
    const token =
      /<!--[\s\S]*?(?:-->|$)|<(\/?)([a-z][^\s\/>]*)((?:"[^"]*"|'[^']*'|[^'">])*)(>?)/gi;
    let m;
    while ((m = token.exec(source))) {
      if (!m[2]) continue;
      const name = m[2].toLowerCase();
      if (!m[4]) return false;
      if (m[1]) {
        if (open.pop() !== name) return false;
      } else if (!VOID.test(name)) {
        open.push(name);
        if (RAW.test(name)) {
          const end = source.toLowerCase().indexOf('</' + name, token.lastIndex);
          if (end < 0) return false;
          token.lastIndex = end;
        }
      }
    }
    return open.length === 0;
  }

  function sameValue(a, b) {
    if (a === b) return true;
    if (!a || !b || typeof a !== 'object' || typeof b !== 'object') return false;
    if (Array.isArray(a) !== Array.isArray(b)) return false;
    const keys = Object.keys(a);
    return (
      keys.length === Object.keys(b).length &&
      keys.every((k) => k in b && sameValue(a[k], b[k]))
    );
  }

  /// Calls the learner's function through a script tag, which also reaches
  /// `const f = ...`, and needs no eval.
  function callFunction(name, args) {
    let result;
    window.__call = (get) => {
      try {
        result = { value: get()(...args) };
      } catch (e) {
        result = null;
      }
    };
    const script = document.createElement('script');
    script.textContent = '__call(() => ' + name + ')';
    quiet = true;
    document.documentElement.append(script);
    quiet = false;
    script.remove();
    delete window.__call;
    return result;
  }

  /// Whether <head> only holds things about the page. The browser moves other
  /// elements to the body, so this reads the source.
  function headHasNoContent(source) {
    const head = /<head\b[^>]*>([\s\S]*?)<\/head\s*>/i.exec(
      source.replace(/<!--[\s\S]*?-->/g, ''),
    );
    return !head?.[1]
      .replace(/<(title|style|script)\b[^>]*>[\s\S]*?<\/\1\s*>/gi, '')
      .replace(/<(meta|link|base)\b[^>]*>/gi, '')
      .trim();
  }

  /// What the learner's code prints when the variable [name] starts with
  /// [value]; null when the code does not declare it.
  function outputWith(code, name, value) {
    const declared = new RegExp(
      '((?:const|let|var)\\s+' + name.replace(/\$/g, '\\$&') + '\\s*=\\s*)' +
        '(?:\\[[^\\]]*\\]|"[^"\\n]*"|\'[^\'\\n]*\'|`[^`]*`|[^;\\n]+)',
    );
    if (!declared.test(code)) return null;
    const changed = code.replace(declared, (_, start) => start + stringify(value));
    const script = document.createElement('script');
    // In a function, so its names do not clash with those of the first run.
    script.textContent =
      '(function () { try {\n' + guard(changed) + '\n} catch (e) {} })()';
    quiet = true;
    captured = [];
    document.documentElement.append(script);
    const printed = captured;
    captured = null;
    quiet = false;
    script.remove();
    return printed;
  }

  function sameLines(actual, expected) {
    return (
      actual?.length === expected.length &&
      actual.every((l, i) => l.trim() === expected[i].trim())
    );
  }

  function sameStyle(element, property, value) {
    const read = () => getComputedStyle(element).getPropertyValue(property);
    const own = element.getAttribute('style');
    // Changes must show at once, not at the end of a transition.
    const still = () =>
      property.startsWith('transition') ||
      element.style.setProperty('transition', 'none', 'important');
    // Set on the element itself: a copy beside it would change the layout.
    still();
    const actual = read();
    element.style.removeProperty(property);
    element.style.setProperty(property, value, 'important');
    const valid = element.style.getPropertyValue(property) !== '';
    const expected = read();
    // Go back without a transition too, or the next check reads it halfway.
    element.setAttribute('style', own ?? '');
    still();
    read();
    if (own === null) element.removeAttribute('style');
    else element.setAttribute('style', own);
    return valid && actual === expected;
  }

  const plain = (text) => text.replace(/\s+/g, ' ').trim().toLowerCase();
  const all = (selector) => [...document.querySelectorAll(selector)];

  const CHECKS = {
    selectorExists: (c) => all(c.selector).length > 0,
    elementCount: (c) => {
      const n = all(c.selector).length;
      return c.min === undefined ? n === c.count : n >= c.min;
    },
    textNotEmpty: (c) => {
      const found = all(c.selector);
      const filled = (e) => plain(e.textContent) !== '';
      // A paragraph around a picture is not an empty one.
      return (
        found.some(filled) &&
        found.every((e) => filled(e) || e.querySelector('img'))
      );
    },
    textContains: (c) =>
      all(c.selector).some((e) => plain(e.textContent).includes(plain(c.text))),
    attributeEquals: (c) =>
      all(c.selector).some((e) => attribute(e, c.attribute) === c.value),
    computedStyleEquals: (c) => {
      const element = document.querySelector(c.selector);
      return !!element && sameStyle(element, c.property, c.value);
    },
    computedStyleNot: (c) => {
      const element = document.querySelector(c.selector);
      return !!element && !sameStyle(element, c.property, c.value);
    },
    tagsClosed: (c, job) =>
      tagsClosed(job.language === 'html' ? job.code : job.html),
    headHasNoContent: (c, job) => headHasNoContent(job.code),
    consoleOutputEquals: (c) => sameLines(lines, c.lines),
    outputWith: (c, job) =>
      sameLines(outputWith(job.code, c.name, c.value), c.lines),
    functionReturns: (c) => {
      const result = callFunction(c.name, c.args);
      return !!result && sameValue(result.value, c.value);
    },
    noErrors: () => errors.length === 0,
  };

  /// Taps an element, or types [text] into it, like the learner's visitor would.
  function act({ selector, text }) {
    const element = document.querySelector(selector);
    if (text === undefined) return element.click();
    element.value = text;
    element.dispatchEvent(new Event('input', { bubbles: true }));
  }

  function verdict(check, job) {
    try {
      check.act?.forEach(act);
      return CHECKS[check.kind](check, job);
    } catch (e) {
      return false;
    }
  }

  // ---- Start ----

  function pageSource(job) {
    if (job.language === 'html') return guardPage(job.code);
    const html = guardPage(job.html);
    if (job.language === 'css') {
      return html + '\n<style>\n' + job.code + '\n</style>';
    }
    const code = guard(job.code).replace(/<\/(?=script)/gi, '<\\/');
    return html + '\n<script>\n' + code + '\n</' + 'script>';
  }

  window.__start = function (job) {
    delete window.__start;
    run = job.run;
    limitMs = job.limitMs;
    window.__tick = tick;
    window.__each = each;
    send({ type: 'ready' });
    takeOverConsole();
    watchErrors();
    // The learner's selectors must only find the learner's elements.
    document
      .querySelectorAll('script, meta:not([name=viewport])')
      .forEach((e) => e.remove());
    guardHandlers();
    watchPictures();
    window.addEventListener('load', () =>
      later(() => {
        watchSize();
        const passed = job.checks.map((c) => verdict(c, job));
        send({ type: 'report', passed: passed, timedOut: timedOut });
      }, 0),
    );
    document.write(pageSource(job));
  };
})();
