import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';

/// Summary after a lesson: XP earned, then the next lesson or home.
class LessonDoneScreen extends StatelessWidget {
  const LessonDoneScreen({super.key, required this.lesson, this.next});

  final Lesson lesson;
  final Lesson? next;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Semantics(
                    header: true,
                    child: Text(
                      'Pelajaran selesai!',
                      style: text.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(lesson.title, style: text.bodyMedium),
                  const SizedBox(height: 4),
                  Text('+${lesson.xp} XP', style: text.titleMedium),
                  const Spacer(),
                  if (next != null) ...[
                    FilledButton(
                      onPressed: () =>
                          context.pushReplacement('/lesson/${next!.id}'),
                      child: const Text('Pelajaran berikutnya'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => context.go('/'),
                    child: const Text('Balik ke beranda'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
