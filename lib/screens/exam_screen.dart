import 'dart:async';
import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../exercises/question_view.dart';
import '../logic/content.dart';
import '../logic/exam.dart';
import '../logic/editor_look.dart';
import '../logic/sync.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/panel.dart';
import '../widgets/progress_bar.dart';
import '../widgets/report_sheet.dart';
import '../widgets/symbol_row.dart';
import 'home_logic.dart';

/// The exam to skip a class: one answer per question, and the result only at
/// the end. Passing opens the next class.
class ExamScreen extends StatefulWidget {
  const ExamScreen({
    super.key,
    required this.course,
    required this.chapter,
    required this.progress,
    required this.account,
  });

  final Course course;
  final Chapter chapter;
  final ProgressStore progress;
  final AccountSync account;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late List<ExamQuestion> _questions;

  /// As many as there are questions once the exam is over.
  final _right = <bool>[];
  List<String>? _answer;
  bool _checking = false;

  /// The sandbox did not start, which says nothing about the answer.
  bool _notChecked = false;
  SandboxSession? _session;

  /// Runs while the buttons ignore taps, so that a double tap on "Jawab" does
  /// not answer the next question too, or skip the result.
  Timer? _settling;
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  String _lastCode = '';

  @override
  void initState() {
    super.initState();
    _code.addListener(_codeChanged);
    _codeFocus.addListener(() => setState(() {}));
    _start();
  }

  @override
  void dispose() {
    _settling?.cancel();
    _session?.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _start() {
    _questions = drawExam(widget.chapter, Random());
    _right.clear();
    _openQuestion();
  }

  bool get _over => _right.length == _questions.length;

  void _openQuestion() {
    _answer = null;
    _checking = _notChecked = false;
    _session?.dispose();
    _session = null;
    if (_over) return;
    final q = _questions[_right.length].exercise;
    if (q is CodeEditStep) {
      _code.text = _lastCode = q.starter;
      _answer = _codeAnswer;
    }
    if (q.checks.isNotEmpty) {
      _session = SandboxSession(
        hidden: q is! CodeEditStep || !q.programFor(['']).hasPage,
      );
    }
  }

  List<String>? get _codeAnswer =>
      _code.text.trim().isEmpty ? null : [_code.text];

  void _codeChanged() {
    // Moving the cursor notifies too.
    if (_code.text == _lastCode) return;
    _lastCode = _code.text;
    _answered(_codeAnswer);
  }

  void _answered(List<String>? answer) => setState(() {
    _answer = answer;
    _checking = _notChecked = false;
  });

  Future<void> _submit(Exercise q) async {
    final answer = _answer;
    if (answer == null || _settling != null) return;
    var right = false;
    if (_session case final session?) {
      setState(() {
        _checking = true;
        _notChecked = false;
      });
      final report = await session.run(
        SandboxJob(q.programFor(answer)!, checks: q.checks),
      );
      // An edit during the run makes this verdict about older code.
      if (!mounted || !identical(answer, _answer)) return;
      // Null when a preview took its place.
      if (report == null || report.failedToLoad) {
        setState(() {
          _checking = false;
          _notChecked = true;
        });
        return;
      }
      right = report.allPassed;
    } else {
      right = q.isCorrect(answer);
    }
    setState(() {
      _right.add(right);
      _settling = Timer(
        const Duration(milliseconds: 400),
        () => setState(() => _settling = null),
      );
      _openQuestion();
    });
    if (_over && _score >= passMark) {
      await widget.progress.passExam(widget.chapter.id);
    }
  }

  int get _score => _right.where((right) => right).length;

  void _close() => context.canPop() ? context.pop() : context.go('/path');

  @override
  Widget build(BuildContext context) {
    final canReport = !_over && widget.account.available;
    final typing = isTyping(context, _codeFocus);
    return ConfirmLeave(
      active: !_over,
      title: 'Keluar dari ujian ini?',
      message: () =>
          'Kamu di soal ${_right.length + 1} dari ${_questions.length}. '
          'Jawabanmu tidak tersimpan, jadi nanti mulai dari awal dengan soal '
          'yang baru.',
      stay: 'Lanjut ujian',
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
                          onPressed: () async {
                            if (!await Navigator.maybePop(context)) _close();
                          },
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ProgressBar(
                            _right.length / _questions.length,
                            height: 4,
                          ),
                        ),
                        if (canReport)
                          TextButton(
                            onPressed: _report,
                            child: const Text('Lapor'),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(_right.length),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                      child: _over ? _result(context) : _question(context),
                    ),
                  ),
                  if (_over)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: IgnorePointer(
                        ignoring: _settling != null,
                        child: _actions(context),
                      ),
                    )
                  else if (_questions[_right.length].exercise
                      case final CodeEditStep q when typing)
                    SymbolRow(controller: _code, language: q.language)
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: FilledButton(
                        onPressed: _answer == null || _checking
                            ? null
                            : () => _submit(_questions[_right.length].exercise),
                        child: Text(_checking ? 'Mengecek...' : 'Jawab'),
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

  void _report() {
    final (:lesson, :exercise) = _questions[_right.length];
    showReportSheet(
      context,
      account: widget.account,
      lessonId: lesson.id,
      exerciseId: exercise.id,
      answer: _answer == null ? null : exercise.textOf(_answer!),
    );
  }

  Widget _question(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          'Soal ${_right.length + 1} dari ${_questions.length}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      const SizedBox(height: 8),
      QuestionView(
        question: _questions[_right.length].exercise,
        code: _code,
        codeFocus: _codeFocus,
        sandbox: _session,
        checking: _checking,
        theme: EditorLook.of(widget.progress.editorTheme),
        onChanged: _answered,
      ),
      if (_notChecked) ...[
        const SizedBox(height: 16),
        Verdict(
          'Jawabanmu belum bisa dicek, dan tidak dihitung salah. Tekan Jawab '
          'sekali lagi.',
          correct: false,
          color: Theme.of(context).extension<Palette>()!.error,
        ),
      ],
    ],
  );

  Widget _result(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    final passed = _score >= passMark;
    final wrong = {
      for (final (i, q) in _questions.indexed)
        if (!_right[i]) q.lesson,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: Rise.all([
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            passed ? 'Kamu lulus!' : 'Belum lulus kali ini',
            style: text.headlineSmall,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          child: Text(
            '$_score dari ${_questions.length} soal benar',
            style: text.titleMedium,
          ),
        ),
        Text(
          passed
              ? 'Semua pelajaran ${widget.chapter.title} sekarang terbuka. '
                    'Kerjakan kapan saja kalau mau XP-nya.'
              : 'Lulusnya mulai dari $passMark. Soal yang salah ada di '
                    'pelajaran ini:',
          style: text.bodyMedium,
        ),
        if (!passed)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (final lesson in wrong)
                    Row(
                      spacing: 12,
                      children: [
                        Icon(lesson.icon, color: p.inkMuted),
                        Expanded(
                          child: Text(lesson.title, style: text.bodyMedium),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ]),
    );
  }

  Widget _actions(BuildContext context) {
    final progress = widget.progress;
    final chapter = widget.chapter;
    if (_score < passMark) {
      // Null when a sync brought in the last lessons meanwhile.
      final first = chapter.lessons
          .where((l) => !progress.isDone(l.id))
          .firstOrNull;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (first != null)
            FilledButton(
              onPressed: () => context.pushReplacement(lessonUrl(first.id)),
              child: Text(
                progressOf(chapter, progress.done) > 0
                    ? 'Lanjutkan belajar'
                    : 'Mulai belajar',
              ),
            ),
          TextButton(
            onPressed: () => setState(_start),
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }
    final next = roadmapOf(widget.course, progress).chapters
        .skipWhile((c) => c != chapter)
        .skip(1)
        .where((c) => progressOf(c, progress.done) < 1)
        .firstOrNull;
    return FilledButton(
      onPressed: () => next == null
          ? context.go('/path')
          : context.pushReplacement(classUrl(next.id, from: 'path')),
      child: Text(next == null ? 'Balik ke Jalur' : 'Lanjut ke ${next.title}'),
    );
  }
}
