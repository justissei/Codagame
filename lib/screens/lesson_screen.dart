import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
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
  String? _picked;
  bool? _correct;
  bool _finishing = false;

  LessonStep get _step => widget.lesson.steps[_index];
  bool get _isLast => _index == widget.lesson.steps.length - 1;

  void _close() => context.canPop() ? context.pop() : context.go('/');

  void _check(MultipleChoiceStep q) =>
      setState(() => _correct = _picked == q.answerId);

  Future<void> _next() async {
    if (!_isLast) {
      setState(() {
        _index++;
        _picked = null;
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
        _picked == null ? null : () => _check(step),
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
    for (final c in q.choices) ...[
      _ChoiceTile(
        text: c.text,
        selected: _picked == c.id,
        // Locked once answered right, so the result stays readable.
        onTap: _correct == true
            ? null
            : () => setState(() {
                _picked = c.id;
                _correct = null;
              }),
      ),
      const SizedBox(height: 8),
    ],
    if (_correct != null) ...[
      const SizedBox(height: 8),
      _Feedback(correct: _correct!, color: _correct! ? p.success : p.error),
    ],
  ];
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: BorderSide(
        color: selected ? p.action : Colors.transparent,
        width: 2,
      ),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: p.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
        ),
      ),
    );
  }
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
