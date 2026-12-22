// Runs the learner's page inside the sandbox and reports back. Web and
// Android load this same file, so a check gives the same verdict on both.
(function () {
  'use strict';

  // Kept before the learner's code can replace them.
  const stringify = JSON.stringify;
  const later = window.setTimeout.bind(window);
  const host = window.parent;
  const native = window.Sandbox;

  let run = 0;
  let quiet = false;
  const lines = [];
  const errors = [];

  function send(message) {
    message.run = run;
    const text = stringify(message);
    if (native) native.postMessage(text);
    else host.postMessage(text, '*');
  }

  function print(level, text) {
    if (!quiet) send({ type: 'console', level: level, text: text });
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
      if (!quiet) lines.push(text);
      print(level, text);
    };
    console.log = console.info = console.debug = console.warn = log('log');
    console.error = log('error');
    // Native dialogs differ per platform, so they all go to the console.
    window.alert = (text) => print('log', show(text === undefined ? '' : text));
    window.confirm = () => false;
    window.prompt = () => null;
    window.open = () => null;
  }

  function watchErrors() {
    window.addEventListener('error', (e) => {
      if (e.message) fail(e.message.replace(/^Uncaught /, ''));
    });
    window.addEventListener('unhandledrejection', (e) => fail(show(e.reason)));
    // A blocked page load would replace the preview with a browser error.
    window.addEventListener('click', (e) => {
      const link = e.target instanceof Element && e.target.closest('a[href]');
      if (link && !link.getAttribute('href').startsWith('#')) e.preventDefault();
    });
    window.addEventListener('submit', (e) => e.preventDefault());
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

  function sameStyle(element, property, value) {
    const actual = getComputedStyle(element).getPropertyValue(property);
    const copy = element.cloneNode(false);
    copy.style.setProperty(property, value, 'important');
    if (!copy.style.getPropertyValue(property)) return false;
    element.after(copy);
    const expected = getComputedStyle(copy).getPropertyValue(property);
    copy.remove();
    return actual === expected;
  }

  const plain = (text) => text.replace(/\s+/g, ' ').trim().toLowerCase();
  const all = (selector) => [...document.querySelectorAll(selector)];

  const CHECKS = {
    selectorExists: (c) => all(c.selector).length > 0,
    elementCount: (c) => all(c.selector).length === c.count,
    textContains: (c) =>
      all(c.selector).some((e) => plain(e.textContent).includes(plain(c.text))),
    attributeEquals: (c) =>
      all(c.selector).some((e) => e.getAttribute(c.attribute) === c.value),
    computedStyleEquals: (c) => {
      const element = document.querySelector(c.selector);
      return !!element && sameStyle(element, c.property, c.value);
    },
    tagsClosed: (c, job) =>
      tagsClosed(job.language === 'html' ? job.code : job.html),
    consoleOutputEquals: (c) =>
      lines.length === c.lines.length &&
      lines.every((l, i) => l.trim() === c.lines[i].trim()),
    functionReturns: (c) => {
      const result = callFunction(c.name, c.args);
      return !!result && sameValue(result.value, c.value);
    },
    noErrors: () => errors.length === 0,
  };

  function verdict(check, job) {
    try {
      return CHECKS[check.kind](check, job);
    } catch (e) {
      return false;
    }
  }

  // ---- Start ----

  function pageSource(job) {
    if (job.language === 'html') return job.code;
    if (job.language === 'css') {
      return job.html + '\n<style>\n' + job.code + '\n</style>';
    }
    const code = job.code.replace(/<\/(?=script)/gi, '<\\/');
    return job.html + '\n<script>\n' + code + '\n</' + 'script>';
  }

  window.__start = function (job) {
    delete window.__start;
    run = job.run;
    send({ type: 'ready' });
    takeOverConsole();
    watchErrors();
    // The learner's selectors must only find the learner's elements.
    document
      .querySelectorAll('script, meta:not([name=viewport])')
      .forEach((e) => e.remove());
    window.addEventListener('load', () =>
      later(() => {
        const passed = job.checks.map((c) => verdict(c, job));
        send({ type: 'report', passed: passed, timedOut: false });
      }, 0),
    );
    document.write(pageSource(job));
  };
})();
