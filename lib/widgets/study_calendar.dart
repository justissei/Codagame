import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/streak.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// A month of days, the ones with a finished lesson filled. Tapping one lists
/// its lessons. A day without lessons is plain, so nothing scolds.
class StudyCalendar extends StatefulWidget {
  const StudyCalendar({
    super.key,
    required this.course,
    required this.progress,
  });

  final Course course;
  final ProgressStore progress;

  @override
  State<StudyCalendar> createState() => _StudyCalendarState();
}

class _StudyCalendarState extends State<StudyCalendar> {
  /// The first of the month shown; null follows today.
  DateTime? _month;
  DateTime? _picked;

  void _show(DateTime month) => setState(() {
    _month = month;
    _picked = null;
  });

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final today = dayOf(widget.progress.now);
    final lessons = <DateTime, List<String>>{};
    for (final a in widget.progress.activity) {
      if (!a.day.isAfter(today)) (lessons[a.day] ??= []).add(a.lessonId);
    }
    // Signing out clears the lessons while this screen is still there.
    final month =
        (lessons.isEmpty ? null : _month) ??
        DateTime.utc(today.year, today.month);
    final next = DateTime.utc(month.year, month.month + 1);
    final length = next.difference(month).inDays;
    final picked = lessons.containsKey(_picked) ? _picked : null;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      '${_months[month.month - 1]} ${month.year}',
                      style: text.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Bulan sebelumnya',
                  onPressed: lessons.keys.any((d) => d.isBefore(month))
                      ? () => _show(DateTime.utc(month.year, month.month - 1))
                      : null,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Bulan berikutnya',
                  onPressed: next.isAfter(today) ? null : () => _show(next),
                ),
              ],
            ),
          ),
          Padding(
            // Narrow, so that a day stays 44 wide on a 360 wide phone.
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (final day in weekdays)
                        Expanded(
                          child: Text(
                            day.substring(0, 3),
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.noScaling,
                            style: text.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
                for (var first = 2 - month.weekday; first <= length; first += 7)
                  Row(
                    children: [
                      for (var n = first; n < first + 7; n++)
                        Expanded(
                          child: n < 1 || n > length
                              ? const SizedBox(height: 48)
                              : _day(
                                  DateTime.utc(month.year, month.month, n),
                                  today,
                                  lessons,
                                ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: picked == null
                    ? [
                        Text(
                          lessons.isEmpty
                              ? 'Hari kamu menyelesaikan pelajaran akan '
                                    'berwarna di sini.'
                              : 'Ketuk tanggal berwarna untuk melihat '
                                    'pelajarannya.',
                          style: text.bodySmall,
                        ),
                      ]
                    : _lessonsOf(picked, lessons[picked]!, text, p),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(
    DateTime day,
    DateTime today,
    Map<DateTime, List<String>> lessons,
  ) {
    final p = Theme.of(context).extension<Palette>()!;
    final count = lessons[day]?.length ?? 0;
    final studied = count > 0;
    final picked = day == _picked;
    void pick() => setState(() => _picked = picked ? null : day);
    return Semantics(
      container: true,
      button: studied,
      selected: studied ? picked : null,
      label: [
        '${day.day} ${_months[day.month - 1]}',
        if (day == today) 'hari ini',
        if (studied) '$count pelajaran',
      ].join(', '),
      onTap: studied ? pick : null,
      excludeSemantics: true,
      child: Pressable(
        enabled: studied,
        scale: Pressable.small,
        child: InkWell(
          onTap: studied ? pick : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 48,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: picked ? p.ink : Colors.transparent,
                width: 2,
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                color: studied ? p.success : null,
                borderRadius: BorderRadius.circular(4),
                border: day == today && !studied
                    ? Border.all(color: p.terracotta, width: 2)
                    : null,
              ),
              child: Center(
                child: Text(
                  '${day.day}',
                  // Seven numbers share the width.
                  textScaler: TextScaler.noScaling,
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    color: studied ? p.surface : p.inkMuted,
                    fontWeight: day == today ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _lessonsOf(
    DateTime day,
    List<String> ids,
    TextTheme text,
    Palette p,
  ) => [
    Text(
      '${weekdays[day.weekday - 1]}, ${day.day} ${_months[day.month - 1]}',
      style: text.bodySmall,
    ),
    for (final id in ids)
      if (widget.course.lessonById(id) case final lesson?)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Icon(lesson.icon, color: p.success),
              const SizedBox(width: 12),
              Expanded(child: Text(lesson.title, style: text.bodyMedium)),
            ],
          ),
        )
      else
        // An older version of the lessons, or a newer one on another phone.
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Satu pelajaran yang tidak ada di versi ini',
            style: text.bodyMedium,
          ),
        ),
  ];
}
