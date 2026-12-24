import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/sync.dart';

/// Summary after a lesson: XP earned, then the next lesson or home.
class LessonDoneScreen extends StatelessWidget {
  const LessonDoneScreen({
    super.key,
    required this.lesson,
    this.next,
    this.repeat = false,
    required this.account,
  });

  final Lesson lesson;
  final Lesson? next;

  /// Finished before, so this time earned no XP.
  final bool repeat;
  final AccountSync account;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
                            'Pelajaran selesai!',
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
                        const Spacer(),
                        ListenableBuilder(
                          listenable: account,
                          builder: (context, _) =>
                              account.available && !account.signedIn
                              ? Padding(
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
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (next != null) ...[
                          FilledButton(
                            onPressed: () =>
                                context.pushReplacement('/lesson/${next!.id}'),
                            child: const Text('Pelajaran berikutnya'),
                          ),
                          const SizedBox(height: 8),
                        ],
                        TextButton(
                          onPressed: () => context.go('/'),
                          child: const Text('Balik ke beranda'),
                        ),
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
