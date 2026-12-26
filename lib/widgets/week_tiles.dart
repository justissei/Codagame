import 'package:material_ui/material_ui.dart';

import '../logic/streak.dart';
import '../theme/palette.dart';
import 'tile_floor.dart';

/// The days of this week that count so far, for a screen reader.
String weekWords(List<DayMark?> week, int today) => [
  for (var i = 0; i < today; i++)
    if (week[i] case final mark?)
      '${weekdays[i]} ${mark == DayMark.saved ? 'ditutup pelindung streak' : 'terisi'}',
  'hari ini ${weekdays[today]}',
  week[today] == DayMark.reached ? 'sudah terisi' : 'belum terisi',
].join(', ');

/// A tile per day of this week. A missed day looks like one still to come.
class WeekTiles extends StatelessWidget {
  const WeekTiles({super.key, required this.week, required this.today});

  /// Monday first.
  final List<DayMark?> week;

  /// The index of today in [week].
  final int today;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: weekWords(week, today),
      excludeSemantics: true,
      child: Row(
        spacing: 4,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                children: [
                  // Seven names share the width, and "Kam" already fills its
                  // tile on a 320 wide screen.
                  Text(
                    weekdays[i].substring(0, 3),
                    maxLines: 1,
                    softWrap: false,
                    textScaler: TextScaler.noScaling,
                    style: text.bodySmall!.copyWith(
                      color: i == today ? p.ink : null,
                      fontWeight: i == today ? FontWeight.w600 : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: TilePainter(
                        week[i] == DayMark.reached
                            ? TileState.finished
                            : i == today
                            ? TileState.next
                            : TileState.empty,
                        p,
                      ),
                      child: week[i] == DayMark.saved
                          ? Icon(
                              Icons.shield_outlined,
                              size: 20,
                              color: p.inkMuted,
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
