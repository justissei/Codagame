import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/access.dart';
import '../logic/content.dart';
import '../logic/exam.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/class_card.dart';
import '../widgets/class_list.dart';
import '../widgets/confirm.dart';
import '../widgets/panel.dart';
import '../widgets/progress_bar.dart';
import '../widgets/pull_to_close.dart';
import 'home_logic.dart';

/// One class, grown out of its card: what it is about, how far along it is,
/// its lessons and one button to go on.
class ClassScreen extends StatelessWidget {
  const ClassScreen({
    super.key,
    required this.course,
    required Chapter this.chapter,
    required this.progress,
    required this.account,
    this.byClass = true,
    this.tag,
  }) : soon = null;

  /// A class that is only announced.
  const ClassScreen.soon({
    super.key,
    required this.course,
    required SoonClass this.soon,
    required this.progress,
    required this.account,
    this.tag,
  }) : chapter = null,
       byClass = true;

  final Course course;
  final Chapter? chapter;
  final SoonClass? soon;
  final ProgressStore progress;
  final AccountSync account;

  /// Opened by itself, not from the roadmap.
  final bool byClass;

  /// The card's [ClassArt.tag].
  final String? tag;

  Future<void> _close(BuildContext context) async {
    final handled = await Navigator.maybePop(context);
    if (!handled && context.mounted) context.go('/classes');
  }

  Future<void> _startExam(BuildContext context) async {
    final sure = await confirm(
      context,
      title: 'Ujian ${chapter!.title}',
      message:
          'Ada $examSize soal dari kelas ini, tanpa petunjuk dan tanpa batas '
          'waktu. Tiap soal dijawab sekali. Kamu lulus kalau benar minimal '
          '$passMark, dan boleh mencoba lagi kapan saja.',
      no: 'Nanti',
      yes: 'Mulai ujian',
    );
    if (context.mounted && sure) context.push('/exam/${chapter!.id}');
  }

  @override
  Widget build(BuildContext context) => PullToClose(
    onClose: () => _close(context),
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: Listenable.merge([progress, account]),
              builder: (context, _) => _content(context),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    final lessons = chapter?.lessons ?? const <Lesson>[];
    final next = lessons.where((l) => !progress.isDone(l.id)).firstOrNull;
    final started = lessons.any((l) => progress.isDone(l.id));
    final lock = byClass || chapter == null
        ? null
        : classLock(course, progress, chapter!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            // A short page can be pulled down too.
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    SizedBox(
                      height: 160,
                      width: double.infinity,
                      child: ExcludeSemantics(
                        child: ClassArt(
                          chapter?.icon ?? soon!.icon,
                          tag: tag,
                          muted: soon != null,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: IconButton(
                        icon: Icon(Icons.arrow_back, color: p.ink),
                        tooltip: 'Kembali',
                        onPressed: () => _close(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ...Rise.all([
                  Semantics(
                    header: true,
                    child: Text(
                      chapter?.title ?? soon!.title,
                      style: text.headlineSmall,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 16),
                    child: Text(
                      chapter?.description ?? soon!.description,
                      style: text.bodyMedium,
                    ),
                  ),
                  if (lessons.isEmpty)
                    Panel(
                      child: Text(
                        'Segera hadir. Isinya masih disiapkan.',
                        style: text.bodyMedium,
                      ),
                    )
                  else ...[
                    _progress(context),
                    if (lock != null) ...[
                      const SizedBox(height: 12),
                      Panel(
                        child: Row(
                          spacing: 12,
                          children: [
                            Icon(Icons.lock_outline, color: p.inkMuted),
                            Expanded(
                              child: Text(
                                classLockText(lock),
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text('Pelajaran', style: text.titleMedium),
                    ),
                    const SizedBox(height: 12),
                  ],
                ]),
                if (chapter case final chapter? when lessons.isNotEmpty)
                  ClassList(
                    course: course,
                    chapter: chapter,
                    progress: progress,
                    account: account,
                    byClass: byClass,
                  ),
              ],
            ),
          ),
        ),
        if (next != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (lock != null)
                  FilledButton(
                    onPressed: () => openClass(context, lock.id, from: 'path'),
                    child: Text('Buka ${lock.title}'),
                  )
                else
                  FilledButton(
                    onPressed: () =>
                        context.push(lessonUrl(next.id, byClass: byClass)),
                    child: Text(
                      needsLogin(course, next.id, account)
                          ? 'Masuk untuk lanjut'
                          : started
                          ? 'Lanjutkan belajar'
                          : 'Mulai belajar',
                    ),
                  ),
                if (!byClass && examOpen(course, progress, chapter!))
                  TextButton(
                    onPressed: () => _startExam(context),
                    child: const Text('Sudah bisa? Ambil ujian'),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _progress(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        CountUp(
          chapter!.lessons.where((l) => progress.isDone(l.id)).length,
          (n) => '$n dari ${chapter!.lessons.length} pelajaran selesai',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        ProgressBar(progressOf(chapter!, progress.done), height: 16),
        if (progress.skipped.contains(chapter!.id))
          Text(
            'Lulus ujian, jadi semua pelajarannya terbuka.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    ),
  );
}
