import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import 'home_logic.dart';

/// Summary after a lesson: XP earned, then the next lesson or home. Once the
/// daily goal is met it says so, and going home becomes the main button.
class LessonDoneScreen extends StatelessWidget {
  const LessonDoneScreen({
    super.key,
    required this.lesson,
    this.next,
    this.repeat = false,
    required this.progress,
    required this.account,
  });

  final Lesson lesson;
  final Lesson? next;

  /// Finished before, so this time earned no XP.
  final bool repeat;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, account]),
    builder: (context, _) => _summary(context),
  );

  Widget _summary(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final goalMet = progress.goalMet;
    void goHome() => context.go('/');
    void goNext() => context.pushReplacement('/lesson/${next!.id}');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // Fills the screen, and scrolls when large text does not fit.
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        Semantics(
                          header: true,
                          child: Text(
                            goalMet
                                ? 'Cukup untuk hari ini!'
                                : 'Pelajaran selesai!',
                            style: text.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(lesson.title, style: text.bodyMedium),
                        const SizedBox(height: 4),
                        if (repeat)
                          Text(
                            'Pelajaran ini sudah pernah selesai, '
                            'jadi XP-mu tetap.',
                            style: text.bodySmall,
                          )
                        else
                          Text('+${lesson.xp} XP', style: text.titleMedium),
                        const SizedBox(height: 4),
                        if (goalMet)
                          Text(
                            'Streak ${progress.streak.days} hari',
                            style: text.titleMedium,
                          )
                        else
                          Text(goalStatus(progress), style: text.bodySmall),
                        const Spacer(),
                        if (account.available && !account.signedIn)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Progresmu baru ada di perangkat ini.',
                                    style: text.bodySmall,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => context.push('/auth'),
                                  child: const Text('Masuk'),
                                ),
                              ],
                            ),
                          ),
                        if (goalMet) ...[
                          FilledButton(
                            onPressed: goHome,
                            child: const Text('Balik ke beranda'),
                          ),
                          if (next != null) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: goNext,
                              child: const Text('Satu lagi'),
                            ),
                          ],
                        ] else ...[
                          if (next != null) ...[
                            FilledButton(
                              onPressed: goNext,
                              child: const Text('Pelajaran berikutnya'),
                            ),
                            const SizedBox(height: 8),
                          ],
                          TextButton(
                            onPressed: goHome,
                            child: const Text('Balik ke beranda'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
