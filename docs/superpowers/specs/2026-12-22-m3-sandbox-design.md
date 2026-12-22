# M3: sandbox, code_edit and checks

Status: approved by the owner on 2026-12-22, including `tagsClosed`.

## Intent

The learner types real code and sees the page it makes. The owner got stuck on HTML for two years out of boredom, so the short loop from typing to result is the point. Answers are judged by running the code, so different spacing, quotes or attribute order still pass (CLAUDE.md sections 5, 8 and 9).

## Goals

- `code_edit` works on the phone and on a computer.
- One `assets/sandbox/harness.js` runs and checks code on web and Android.
- All check kinds from CLAUDE.md section 8, plus `tagsClosed` (below).
- `fill_blank` questions about code are checked by running them.
- An endless loop ends after 2 seconds with "Kodemu kelamaan jalan, mungkin ada loop yang nggak berhenti". The app never freezes for longer.
- No network request can leave the sandbox.

## Non-goals

- Syntax colours, autocomplete, auto-indent.
- Saving unfinished code. Closing a lesson midway saves nothing, as in M1.
- The mini project screen, new CSS or JavaScript lessons (M7).
- Line numbers in JavaScript error messages.

## What the learner sees

Chosen by the owner: tabs, not a stacked preview.

```
Tab Kode                  Tab Hasil (after Cek)
+--------------------+    +--------------------+
| Tambahkan judul    |    | Tambahkan judul    |
| [Kode]  Hasil      |    |  Kode  [Hasil]     |
| 1 <h1>Halo         |    | +----------------+ |
| 2 <p>Ini aku.</p>  |    | | Halo           | |
|                    |    | | Ini aku.       | |
| Ulang dari awal    |    | +----------------+ |
+--------------------+    | v Ada judul h1     |
| < > / = " { } ( )  |    | x Belum ada        |
|      keyboard      |    |   paragraf kedua   |
+--------------------+    | [  Cek jawaban  ]  |
                          +--------------------+
```

- Opening Hasil runs the current code at once. Side by side, the preview updates 500 ms after the last key. A hidden preview does not run, because the web cannot run a view that is not shown.
- Opening Hasil closes the keyboard.
- "Cek jawaban" runs the code, opens Hasil and lists every check as passed or missing, with an icon and text. Hints appear after the first miss, as in M2. Editing after a check clears the list.
- The console sits under the preview and only shows when it has output or an error.
- "Ulang dari awal" restores the starter code after a confirmation. It is disabled while the code is unchanged.
- Symbol row above the keyboard: `< > / { } ( ) ; = " ' :`. Each button is at least 48 dp and inserts at the cursor. It moves here from M6 in this simple form, because typing HTML on a phone is painful without it. It shows on Android and iOS, including their browsers, while the editor has focus, and takes the place of the Cek button until the keyboard closes.
- From 640 px of content width, code and result sit side by side with no tabs. The 720 px maximum stays.
- The preview is always a white page, like a browser, in light and dark mode.
- Lines do not wrap. The editor scrolls sideways and has line numbers.
- Autocorrect, suggestions and smart quotes are off in the editor.

`fill_blank` keeps its look. Its code runs in a sandbox that is not shown.

## Content

```json
{ "kind": "code_edit", "id": "q5", "prompt": "...", "hints": ["..."],
  "language": "html",
  "starter": "<p>Halo</p>",
  "solution": "<h1>Aku</h1>\n<p>Halo</p>",
  "checks": [
    { "kind": "selectorExists", "selector": "h1",
      "label": "Ada judul h1",
      "message": "Belum ada judul h1 di halamanmu" }
  ] }
```

- `language` is `html`, `css` or `js`. `css` and `js` may add `html`, a fixed page the code works on. `starter` may be empty.
- `label` is shown when a check passes, `message` when it fails. Both are required.
- `fill_blank` has either `accepted` (not code) or `checks` plus `solution` (one token per blank), never both.
- `fromJson` rejects unknown check kinds, missing or mistyped fields, an empty `checks`, and an unknown `language`.

| Check | Fields | Passes when |
|---|---|---|
| `selectorExists` | `selector` | at least one match |
| `elementCount` | `selector`, `count` | exactly `count` matches |
| `textContains` | `selector`, `text` | a match contains the text, ignoring case and repeated spaces |
| `attributeEquals` | `selector`, `attribute`, `value` | a match has that exact value |
| `computedStyleEquals` | `selector`, `property`, `value` | the first match computes to the same style as `value`, so `red` equals `#f00` |
| `tagsClosed` | none | every tag that needs a closing tag has the right one |
| `consoleOutputEquals` | `lines` | console lines are equal, ignoring spaces at the ends |
| `functionReturns` | `name`, `args`, `value` | the result equals `value` as JSON |
| `noErrors` | none | nothing threw |

### Why `tagsClosed`

Tested in Chromium and Firefox: browsers repair broken HTML. `<p>Aku</h1>` becomes a correct paragraph and `<h1>Halo` becomes a correct heading. Without this check a learner passes a lesson about closing tags with the closing tag missing. It is not in CLAUDE.md section 8. It reads the source instead of the result, but only the pairing of tags, so spacing and quotes still do not matter. A lesson opts in by listing it. Void tags such as `img` and `br` never need closing.

## Safety

- Web: `<iframe sandbox="allow-scripts" srcdoc>`, never `allow-same-origin`. Native: `webview_flutter` with the same document, results through a `JavaScriptChannel`.
- Sandbox CSP as in CLAUDE.md section 9, plus `form-action 'none'` and `base-uri 'none'`.
- That CSP does not stop `location = ...` or a clicked link. `web/index.html` therefore gets a CSP with `frame-src 'none'`, which blocks it in Chromium and Firefox while `srcdoc` still runs. Native refuses every navigation after the first load.
- The app accepts a message only from its own sandbox and only for the current run, by run id.
- `functionReturns` calls the function through an inline script, so `unsafe-eval` is not needed.

### Endless loops

Measured with an 8 second loop in a sandboxed iframe: Chromium kept the page responsive, Firefox froze it, and Chromium with iframe isolation turned off froze it too. A timer in the app is therefore not enough.

- The harness adds a time check to the condition of every `while`, `do while` and `for (;;)` before running a script, including scripts and event handlers inside the learner's HTML. It skips strings, comments, templates and regular expressions. `for...of` is covered too. If the changed script no longer parses, it does not run and shows as a syntax error, never as a freeze.
- Limit: 2 seconds for a check, 200 ms for the live preview, so typing never stalls for long.
- The app also waits at most 3 seconds for an answer once the sandbox has started, then rebuilds the sandbox and shows the same message.

## Approaches

The owner leaves technical choices to the builder.

| Question | Chosen | Rejected |
|---|---|---|
| Endless loops | own guard in the harness, small, works in every browser | Acorn parser: more exact but a new library. Web Worker: safest but cannot touch the page, which the to-do project needs |
| Editor | Flutter `TextField` with line numbers and symbol row | editor package: colours, but a new library and fragile with Android keyboards |
| Testing the harness | `flutter test` starts headless Chromium on the laptop | jsdom: faster, but its CSS results cannot be trusted |

New dependencies, both already named in CLAUDE.md section 9: `webview_flutter` and `web`.

## Tests

- Every check kind has a passing and a failing case in Chromium, plus different quotes, spacing and attribute order.
- Loop guard: `while(true){}`, `for(;;){}`, `do{}while(true)`, loops without braces, nested loops, and the word `while` inside strings and comments. Normal loops keep their result.
- No network: a local server records requests while code tries fetch, an image, a link, a form and `location`. The count must be 0.
- Content: each `code_edit` and code `fill_blank` solution passes its checks, and each starter fails at least one.
- If Chromium is missing, these tests fail with a message that says how to install it. They are never skipped silently.
- Widget tests use a fake sandbox for tabs, symbol row, reset, check list, console and the 3 second fallback.
- By hand: phone and web, light and dark, including an endless loop in both.

## Lesson content in M3

- Lesson 3 gains one `code_edit` question as its last step, and becomes 5 minutes.
- Lesson 2 question 4 moves from `accepted` to `checks`, using `tagsClosed`.
- CSS and JavaScript checks are proven by tests until M7 adds lessons.

## Left to the builder

- Names and shape of the Dart sandbox interface, and how web and native are selected.
- How the hidden sandbox for `fill_blank` is mounted.
- How console values are printed, as long as strings appear as typed and objects are readable.
- The exact wording of the new question, following the content checklist.
