import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../exercises/multiple_choice_exercise.dart';
import '../widgets/markdown_text.dart';

/// Plays one lesson step by step; stores it as finished on the last step.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lesson, required this.progress});

  final Lesson lesson;
  final ProgressStore progress;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int _index = 0;
  List<String>? _answer;
  bool? _correct;
  bool _finishing = false;

  LessonStep get _step => widget.lesson.steps[_index];
  bool get _isLast => _index == widget.lesson.steps.length - 1;

  void _close() => context.canPop() ? context.pop() : context.go('/');

  void _check(Exercise q) => setState(() => _correct = q.isCorrect(_answer!));

  void _answered(List<String>? answer) => setState(() {
    _answer = answer;
    _correct = null;
  });

  Future<void> _next() async {
    if (!_isLast) {
      setState(() {
        _index++;
        _answer = null;
        _correct = null;
      });
      return;
    }
    if (_finishing) return;
    _finishing = true;
    await widget.progress.markDone(widget.lesson.id);
    if (mounted) context.pushReplacement('/lesson/${widget.lesson.id}/done');
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final step = _step;

    final (String label, VoidCallback? onPressed) = switch (step) {
      ExplainStep() => ('Lanjut', _next),
      MultipleChoiceStep() when _correct == true => ('Lanjut', _next),
      MultipleChoiceStep() => (
        'Cek jawaban',
        _answer == null ? null : () => _check(step),
      ),
      // Wired up in M2 Task 4; no content uses these kinds yet.
      ParsonsStep() || FillBlankStep() => throw UnimplementedError(),
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Tutup',
                        onPressed: _close,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: (_index + 1) / widget.lesson.steps.length,
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(2),
                          color: p.tileSage,
                          backgroundColor: p.tileEmpty,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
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
                        ExplainStep(:final markdown, :final code) => [
                          MarkdownText(markdown),
                          if (code != null) ...[
                            const SizedBox(height: 16),
                            CodeBlock(code),
                          ],
                        ],
                        MultipleChoiceStep() => _question(step, p, text),
                        ParsonsStep() ||
                        FillBlankStep() => throw UnimplementedError(),
                      },
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: FilledButton(onPressed: onPressed, child: Text(label)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _question(MultipleChoiceStep q, Palette p, TextTheme text) => [
    Semantics(header: true, child: Text(q.prompt, style: text.titleMedium)),
    const SizedBox(height: 16),
    KeyedSubtree(
      key: ValueKey(_index),
      child: MultipleChoiceExercise(
        step: q,
        // Locked once answered right, so the result stays readable.
        locked: _correct == true,
        onChanged: _answered,
      ),
    ),
    if (_correct != null) ...[
      const SizedBox(height: 8),
      _Feedback(correct: _correct!, color: _correct! ? p.success : p.error),
    ],
  ];
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.correct, required this.color});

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
            correct ? 'Benar!' : 'Belum tepat, coba lagi.',
            style: Theme.of(context).textTheme.bodyMedium!
                .copyWith(color: color),
          ),
        ),
      ],
    ),
  );
}
