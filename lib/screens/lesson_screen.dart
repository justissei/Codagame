import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../logic/sync.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../exercises/code_edit_exercise.dart';
import '../exercises/fill_blank_exercise.dart';
import '../exercises/multiple_choice_exercise.dart';
import '../exercises/parsons_exercise.dart';
import '../widgets/confirm_leave.dart';
import 'home_logic.dart';
import '../widgets/markdown_text.dart';
import '../widgets/report_sheet.dart';
import '../widgets/sandbox_preview.dart';
import '../widgets/symbol_row.dart';

/// Plays one lesson step by step; stores it as finished on the last step.
class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.lesson,
    required this.progress,
    required this.account,
    required this.place,
    this.byClass = false,
  });

  final Lesson lesson;
  final ProgressStore progress;
  final AccountSync account;

  /// What "Terakhir dipelajari" remembers, see [placeOf].
  final String place;

  /// Opened from its class, not from the roadmap.
  final bool byClass;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int _index = 0;
  List<String>? _answer;

  /// The answer the last verdict was about; a report is most likely about it.
  List<String>? _judged;
  bool? _correct;
  bool _missedOnce = false;
  int _hintsShown = 0;
  bool _finishing = false;
  bool _checking = false;
  SandboxReport? _report;
  SandboxSession? _session;
  final _endKey = GlobalKey();

  // The code of a code_edit step; the symbol row below needs them too.
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  String _lastCode = '';

  @override
  void initState() {
    super.initState();
    _code.addListener(_codeChanged);
    _codeFocus.addListener(() => setState(() {}));
    _openStep();
    // Beranda listens and is being built around this.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.progress.visited(widget.place),
    );
  }

  @override
  void dispose() {
    _session?.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  List<String>? get _codeAnswer =>
      _code.text.trim().isEmpty ? null : [_code.text];

  void _codeChanged() {
    // Moving the cursor notifies too.
    if (_code.text == _lastCode) return;
    _lastCode = _code.text;
    if (widget.lesson.isProject) {
      widget.progress.saveDraft(widget.lesson.id, _code.text);
    }
    _answered(_codeAnswer);
  }

  /// Each step that runs code gets a fresh sandbox.
  void _openStep() {
    final step = _step;
    if (step is CodeEditStep) {
      _lastCode = widget.lesson.isProject
          ? widget.progress.draftOf(widget.lesson.id) ?? step.starter
          : step.starter;
      _code.text = _lastCode;
      _answer = _codeAnswer;
    }
    _session?.dispose();
    _session = switch (step) {
      Exercise(:final checks) when checks.isNotEmpty => SandboxSession(
        hidden: step is! CodeEditStep || !step.programFor(['']).hasPage,
      ),
      ExplainStep(:final program?) => SandboxSession(
        hidden: !program.hasPage,
      )..run(SandboxJob(program, limitMs: 200)),
      _ => null,
    };
  }

  /// Brings the feedback and hint button into view on short screens.
  void _showEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final end = _endKey.currentContext;
    if (end != null && end.mounted) Scrollable.ensureVisible(end, alignment: 1);
  });

  LessonStep get _step => widget.lesson.steps[_index];
  bool get _isLast => _index == widget.lesson.steps.length - 1;

  void _close() => context.canPop() ? context.pop() : context.go('/');

  String _whatLeavingDoes() {
    final kept = widget.lesson.isProject
        ? 'Kodemu tersimpan di HP ini dan bisa dilanjutkan nanti.'
        : 'Kamu di langkah ${_index + 1} dari ${widget.lesson.steps.length}. '
              'Langkahmu tidak tersimpan, jadi nanti mulai dari awal.';
    final xp = widget.progress.isDone(widget.lesson.id)
        ? 'XP yang sudah kamu dapat tetap ada.'
        : 'XP-nya baru kamu dapat setelah selesai.';
    return '$kept $xp';
  }

  Future<void> _check(Exercise q) async {
    final answer = _answer!;
    final session = _session;
    SandboxReport? report;
    if (session != null) {
      setState(() {
        _checking = true;
        _report = null;
        _correct = null;
      });
      report = await session.run(
        SandboxJob(q.programFor(answer)!, checks: q.checks),
      );
      // An edit during the run makes this verdict about older code.
      if (!mounted || !identical(answer, _answer)) return;
      if (report == null) {
        // A preview took its place; let the learner check again.
        setState(() => _checking = false);
        return;
      }
    }
    setState(() {
      _checking = false;
      _report = report;
      // A sandbox that did not start says nothing about the answer.
      if (report?.failedToLoad ?? false) return;
      _judged = answer;
      _correct = report?.allPassed ?? q.isCorrect(answer);
      if (!_correct!) _missedOnce = true;
    });
    _showEnd();
  }

  void _answered(List<String>? answer) => setState(() {
    _answer = answer;
    _correct = null;
    _report = null;
    _checking = false;
  });

  void _reportProblem(Exercise q) {
    final answer = _checking ? _answer : _judged ?? _answer;
    showReportSheet(
      context,
      account: widget.account,
      lessonId: widget.lesson.id,
      exerciseId: q.id,
      answer: answer == null ? null : q.textOf(answer),
    );
  }

  Future<void> _next() async {
    if (!_isLast) {
      setState(() {
        _index++;
        _answer = null;
        _judged = null;
        _missedOnce = false;
        _hintsShown = 0;
        _correct = null;
        _report = null;
        _openStep();
      });
      return;
    }
    if (_finishing) return;
    _finishing = true;
    final repeat = widget.progress.isDone(widget.lesson.id);
    await widget.progress.markDone(widget.lesson.id);
    if (!mounted) return;
    context.pushReplacement(
      lessonUrl(
        widget.lesson.id,
        byClass: widget.byClass,
        done: true,
        repeat: repeat,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final step = _step;

    final (String label, VoidCallback? onPressed) = switch (step) {
      ExplainStep() => ('Lanjut', _next),
      Exercise() when _correct == true => ('Lanjut', _next),
      Exercise() when _checking => ('Mengecek...', null),
      Exercise() => (
        'Cek jawaban',
        _answer == null ? null : () => _check(step),
      ),
    };

    // Android keeps the focus after its keyboard is closed, so focus alone
    // would hide the button for good.
    final typing =
        _codeFocus.hasFocus &&
        MediaQuery.viewInsetsOf(context).bottom > 0 &&
        switch (defaultTargetPlatform) {
          TargetPlatform.android || TargetPlatform.iOS => true,
          _ => false,
        };

    final canReport = step is Exercise && widget.account.available;

    return ConfirmLeave(
      title: widget.lesson.isProject
          ? 'Keluar dari proyek ini?'
          : 'Keluar dari pelajaran ini?',
      message: _whatLeavingDoes,
      stay: 'Lanjut belajar',
      onLeave: _close,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(8, 8, canReport ? 8 : 20, 0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: (_index + 1) / widget.lesson.steps.length,
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(4),
                            color: p.tileSage,
                            backgroundColor: p.tileEmpty,
                          ),
                        ),
                        if (canReport)
                          TextButton(
                            onPressed: () => _reportProblem(step),
                            child: const Text('Lapor'),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    // Builds every child (unlike ListView) so the end can be
                    // scrolled into view; keyed so each step starts at the top.
                    child: SingleChildScrollView(
                      key: ValueKey(_index),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_index == 0) ...[
                            Semantics(
                              header: true,
                              child: Text(
                                widget.lesson.title,
                                style: text.headlineSmall,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          ...switch (step) {
                            ExplainStep(
                              :final markdown,
                              :final code,
                              :final program,
                            ) =>
                              [
                                MarkdownText(markdown),
                                if (code != null) ...[
                                  const SizedBox(height: 16),
                                  if (program
                                      case CodeProgram(
                                        :final html,
                                        :final language,
                                      )
                                      when html.isNotEmpty) ...[
                                    _NamedCode('HTML', html),
                                    const SizedBox(height: 12),
                                    _NamedCode(_languages[language]!, code),
                                  ] else
                                    CodeBlock(code),
                                ],
                                if (_session case final session?) ...[
                                  const SizedBox(height: 16),
                                  if (program!.hasPage) ...[
                                    Text('Hasilnya', style: text.bodySmall),
                                    const SizedBox(height: 4),
                                  ],
                                  ProgramOutput(session, program, height: 200),
                                ],
                              ],
                            Exercise() => _question(step, p, text),
                          },
                        ],
                      ),
                    ),
                  ),
                  if (step is CodeEditStep && typing)
                    SymbolRow(controller: _code, language: step.language)
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: FilledButton(
                        onPressed: onPressed,
                        child: Text(label),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _question(Exercise q, Palette p, TextTheme text) {
    // Locked once answered right, so the result stays readable.
    final locked = _correct == true;
    final hintsLeft = _missedOnce && !locked && _hintsShown < q.hints.length;
    return [
      Semantics(header: true, child: Text(q.prompt, style: text.titleMedium)),
      const SizedBox(height: 16),
      if (q case MultipleChoiceStep(:final code?)) ...[
        CodeBlock(code),
        const SizedBox(height: 16),
      ],
      // The page that the css or js in the question works on.
      if (q case FillBlankStep(:final html) || CodeEditStep(:final html)
          when html.isNotEmpty) ...[
        _NamedCode('HTML', html),
        const SizedBox(height: 16),
      ],
      KeyedSubtree(
        key: ValueKey(_index),
        child: switch (q) {
          MultipleChoiceStep() => MultipleChoiceExercise(
            step: q,
            locked: locked,
            onChanged: _answered,
          ),
          ParsonsStep() => ParsonsExercise(
            step: q,
            locked: locked,
            onChanged: _answered,
          ),
          FillBlankStep() => FillBlankExercise(
            step: q,
            locked: locked,
            onChanged: _answered,
          ),
          CodeEditStep() => CodeEditExercise(
            step: q,
            controller: _code,
            focusNode: _codeFocus,
            sandbox: _session!,
            checking: _checking,
            report: _report,
            locked: locked,
            theme: Reward.of(widget.progress.editorTheme),
            showGoals: widget.lesson.isProject,
          ),
        },
      ),
      if (_correct != null || _report != null) ...[
        const SizedBox(height: 16),
        _Feedback(
          switch (_report) {
            SandboxReport(failedToLoad: true) =>
              'Hasilnya belum bisa dimuat. Coba cek sekali lagi.',
            SandboxReport(timedOut: true) => loopMessage,
            _ => locked ? 'Benar!' : 'Belum tepat, coba lagi.',
          },
          correct: locked,
          color: locked ? p.success : p.error,
        ),
      ],
      if (_hintsShown > 0)
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, h) in q.hints.take(_hintsShown).indexed) ...[
                const SizedBox(height: 16),
                Text(
                  'Petunjuk ${i + 1}',
                  style: text.bodySmall!.copyWith(color: p.inkMuted),
                ),
                const SizedBox(height: 4),
                Text(h, style: text.bodyMedium),
              ],
            ],
          ),
        ),
      if (hintsLeft) ...[
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            // No side padding, so the label lines up with the text above.
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () {
              setState(() => _hintsShown++);
              _showEnd();
            },
            child: const Text('Minta petunjuk'),
          ),
        ),
      ],
      SizedBox(key: _endKey),
    ];
  }
}

const _languages = {'html': 'HTML', 'css': 'CSS', 'js': 'JavaScript'};

/// A code sample under the name of its language, where two stand together.
class _NamedCode extends StatelessWidget {
  const _NamedCode(this.name, this.code);

  final String name;
  final String code;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(name, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      CodeBlock(code),
    ],
  );
}

class _Feedback extends StatelessWidget {
  const _Feedback(this.message, {required this.correct, required this.color});

  final String message;
  final bool correct;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        Icon(
          correct ? Icons.check_circle_outline : Icons.error_outline,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium!
                .copyWith(color: color),
          ),
        ),
      ],
    ),
  );
}
