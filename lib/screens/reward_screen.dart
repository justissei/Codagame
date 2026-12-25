import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../widgets/editor_sample.dart';
import '../widgets/reward_box.dart';

/// A chapter's reward box: locked, ready to open, or open with its contents.
class RewardScreen extends StatefulWidget {
  const RewardScreen({
    super.key,
    required this.chapter,
    required this.reward,
    required this.progress,
  });

  final Chapter chapter;
  final Reward reward;
  final ProgressStore progress;

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen>
    with SingleTickerProviderStateMixin {
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: _isOpen ? 1 : 0,
  );

  bool get _isOpen => widget.progress.openedBoxes.contains(widget.chapter.id);

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_changed);
  }

  @override
  void dispose() {
    widget.progress.removeListener(_changed);
    _opening.dispose();
    super.dispose();
  }

  void _changed() {
    if (_isOpen && _opening.isDismissed) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _opening.value = 1;
      } else {
        _opening.animateTo(1, curve: settle);
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reward = widget.reward;
    final progress = widget.progress;
    final lessons = widget.chapter.lessons;
    final state = boxStateOf(widget.chapter, progress)!;
    final text = Theme.of(context).textTheme;
    final inUse = progress.editorTheme == reward.chapterId;

    const contents =
        'Isinya satu tema warna untuk editor kode, satu stiker ubin, dan satu '
        'pelindung streak.';
    final (title, body) = switch (state) {
      BoxState.locked => (
        'Kotak ini masih terkunci',
        'Selesaikan semua pelajaran ${widget.chapter.title} dulu. '
            'Sekarang ${lessons.where((l) => progress.isDone(l.id)).length} '
            'dari ${lessons.length}. $contents',
      ),
      BoxState.ready => (
        '${widget.chapter.title} selesai!',
        'Kotak hadiahnya siap dibuka. $contents',
      ),
      BoxState.opened => (
        'Ini hadiahmu',
        'Stiker "${reward.stickerName}" sekarang terpasang di '
            '${widget.chapter.title} di Jalur. Kamu juga dapat satu pelindung '
            'streak. Kalau simpananmu penuh, pelindungnya masuk begitu ada '
            'tempat.',
      ),
    };
    final toPath = TextButton(
      onPressed: () => context.go('/path'),
      child: const Text('Balik ke jalur'),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Tutup',
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go('/path'),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: RewardBox(reward: reward, opening: _opening),
                        ),
                        const SizedBox(height: 24),
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(title, style: text.headlineSmall),
                        ),
                        const SizedBox(height: 8),
                        Text(body, style: text.bodyMedium),
                        const SizedBox(height: 24),
                        ...switch (state) {
                          BoxState.locked => [toPath],
                          BoxState.ready => [
                            FilledButton(
                              onPressed: () =>
                                  progress.claim(widget.chapter.id),
                              child: const Text('Buka kotak'),
                            ),
                          ],
                          BoxState.opened => [
                            Text(
                              'Tema editor "${reward.themeName}"',
                              style: text.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            EditorSample(
                              '<h1>Halo!</h1>\n<p>Aku belajar web.</p>',
                              reward: reward,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              inUse
                                  ? 'Tema ini sedang dipakai di editor.'
                                  : 'Bisa diganti kapan saja di Pengaturan.',
                              style: text.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            if (!inUse) ...[
                              FilledButton(
                                onPressed: () =>
                                    progress.setEditorTheme(reward.chapterId),
                                child: const Text('Pakai tema ini'),
                              ),
                              const SizedBox(height: 8),
                            ],
                            toPath,
                          ],
                        },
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
