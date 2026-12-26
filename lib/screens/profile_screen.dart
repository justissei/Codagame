import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/profile.dart';
import '../logic/rewards.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../store/progress_store.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/class_card.dart';
import '../widgets/ends.dart';
import '../widgets/progress_bar.dart';
import '../widgets/row_group.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/study_calendar.dart';
import 'home_logic.dart';

/// Profil: who the learner is, what they reached, and the days they studied.
/// The gear leads to Pengaturan.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.course,
    required this.progress,
    this.toCalendar,
  });

  final Course course;
  final ProgressStore progress;

  /// Scrolls to the calendar whenever this becomes another number.
  final int? toCalendar;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Course get course => widget.course;
  ProgressStore get progress => widget.progress;
  final _calendar = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.toCalendar != null) _showCalendar();
  }

  @override
  void didUpdateWidget(ProfileScreen old) {
    super.didUpdateWidget(old);
    if (widget.toCalendar != null && widget.toCalendar != old.toCalendar) {
      _showCalendar();
    }
  }

  void _showCalendar() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_calendar.currentContext case final at?) {
      Scrollable.ensureVisible(
        at,
        duration: motion(context, 300),
        curve: settle,
      );
    }
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: progress,
            // Not a ListView: that forgets the calendar's month once it is far
            // off.
            builder: (context, _) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: Rise.all([
                  _head(context),
                  const SizedBox(height: 24),
                  _achievements(context),
                  const SizedBox(height: 24),
                  _roadmap(context),
                  const SizedBox(height: 24),
                  CardGrid(
                    cards: [
                      for (final c in course.chapters)
                        if (c.lessons.isNotEmpty) _class(context, c),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Rise copies the key of its child, so not on the child itself.
                  SizedBox(
                    child: StudyCalendar(
                      key: _calendar,
                      course: course,
                      progress: progress,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _head(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final about = progress.about;
    final role = Role.of(about.role);
    final stickers = shownStickers(course, progress);
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ProfilePhoto(
                  photoOf(course, progress),
                  frame: frameOf(progress),
                  size: 112,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  progress.name.isEmpty ? 'Belum ada nama' : progress.name,
                  textAlign: TextAlign.center,
                  style: progress.name.isEmpty
                      ? text.headlineSmall!.copyWith(color: p.inkMuted)
                      : text.headlineSmall,
                ),
              ),
              if (role != null) ...[
                const SizedBox(height: 4),
                Text(
                  role.title,
                  textAlign: TextAlign.center,
                  style: text.labelLarge,
                ),
              ],
              if (about.bio.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  about.bio,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(color: p.inkMuted),
                ),
              ],
              if (stickers.isNotEmpty) ...[
                const SizedBox(height: 16),
                Semantics(
                  container: true,
                  label: 'Stiker: ${stickers.map((s) => s.title).join(', ')}',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [for (final s in stickers) StickerTile(s)],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Center(
                child: FilledButton(
                  style: smallButton,
                  onPressed: () => context.push('/profile/edit'),
                  child: const Text('Ubah profil'),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Pengaturan',
            onPressed: () => context.push('/settings'),
          ),
        ),
      ],
    );
  }

  Widget _achievements(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final value = Theme.of(context).textTheme.headlineSmall!;
    final xp = totalXp(course, progress);
    return RowGroup(
      title: 'Pencapaian',
      children: [
        for (final (icon, name, shown) in [
          (
            Icons.local_fire_department_outlined,
            'Streak terpanjang',
            CountUp(progress.bestStreak, (n) => '$n hari', style: value),
          ),
          (
            Icons.military_tech_outlined,
            'Rank',
            Text(Tier.of(levelOf(xp)).title, style: value),
          ),
          (Icons.bolt_outlined, 'XP', CountUp(xp, (n) => '$n', style: value)),
        ])
          GroupBox(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: MergeSemantics(
              child: Row(
                spacing: 16,
                children: [
                  Icon(icon, color: p.inkMuted),
                  Expanded(
                    child: Ends(
                      Text(name, style: Theme.of(context).textTheme.bodyMedium),
                      shown,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _roadmap(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final roadmap = roadmapOf(course, progress);
    final lessons = [for (final c in roadmap.chapters) ...c.lessons];
    final done = lessons.where((l) => progress.isDone(l.id)).length;
    return RowGroup(
      title: 'Roadmap',
      children: [
        GroupBox(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Ends(
                  Text(roadmap.title, style: text.titleMedium),
                  CountUp(
                    done,
                    (n) => '$n dari ${lessons.length} pelajaran',
                    style: text.bodySmall,
                  ),
                ),
                const SizedBox(height: 12),
                ProgressBar(done / lessons.length),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _class(BuildContext context, Chapter c) => ClassCard(
    icon: c.icon,
    title: c.title,
    status: classStatus(c, progress.done),
    progress: progressOf(c, progress.done),
    tag: classTag(c.id, from: 'profile'),
    onTap: () => openClass(context, c.id, from: 'profile'),
  );
}
