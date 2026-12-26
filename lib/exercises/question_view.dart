import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/editor_look.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../widgets/markdown_text.dart';
import 'code_edit_exercise.dart';
import 'fill_blank_exercise.dart';
import 'multiple_choice_exercise.dart';
import 'parsons_exercise.dart';

/// One question with everything needed to answer it. The screen around it owns
/// the answer and the checking.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.question,
    required this.code,
    required this.codeFocus,
    required this.sandbox,
    required this.checking,
    this.report,
    this.locked = false,
    this.theme,
    this.showGoals = false,
    required this.onChanged,
  });

  final Exercise question;

  /// The code of a code_edit question.
  final TextEditingController code;
  final FocusNode codeFocus;

  /// Null for a question without checks.
  final SandboxSession? sandbox;
  final bool checking;
  final SandboxReport? report;
  final bool locked;

  /// See [CodeEditExercise.theme] and [CodeEditExercise.showGoals].
  final EditorLook? theme;
  final bool showGoals;

  /// Null while the answer is not complete. Typing goes through [code].
  final ValueChanged<List<String>?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          question.prompt,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      const SizedBox(height: 16),
      if (question case MultipleChoiceStep(:final code?)) ...[
        CodeBlock(code),
        const SizedBox(height: 16),
      ],
      // The page that the css or js in the question works on.
      if (question case FillBlankStep(:final html) || CodeEditStep(:final html)
          when html.isNotEmpty) ...[
        NamedCode('HTML', html),
        const SizedBox(height: 16),
      ],
      switch (question) {
        final MultipleChoiceStep q => MultipleChoiceExercise(
          step: q,
          locked: locked,
          onChanged: onChanged,
        ),
        final ParsonsStep q => ParsonsExercise(
          step: q,
          locked: locked,
          onChanged: onChanged,
        ),
        final FillBlankStep q => FillBlankExercise(
          step: q,
          locked: locked,
          onChanged: onChanged,
        ),
        final CodeEditStep q => CodeEditExercise(
          step: q,
          controller: code,
          focusNode: codeFocus,
          sandbox: sandbox!,
          checking: checking,
          report: report,
          locked: locked,
          theme: theme,
          showGoals: showGoals,
        ),
      },
    ],
  );
}

const languageNames = {'html': 'HTML', 'css': 'CSS', 'js': 'JavaScript'};

/// A code sample under the name of its language, where two stand together.
class NamedCode extends StatelessWidget {
  const NamedCode(this.name, this.code, {super.key});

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

/// What came of a check, read out by screen readers.
class Verdict extends StatelessWidget {
  const Verdict(
    this.message, {
    super.key,
    required this.correct,
    required this.color,
  });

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
