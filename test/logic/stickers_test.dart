import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/stickers.dart';

import '../support/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a level starts exactly on its XP', () {
    expect(
      [for (var l = 1; l <= 9; l++) xpForLevel(l)],
      [
        ...[0, 20, 50, 90, 140, 200, 270, 350, 440],
      ],
    );
    expect(levelOf(0), 1);
    expect(levelOf(19), 1);
    expect(levelOf(20), 2);
    expect(levelOf(439), 8);
    expect(levelOf(440), 9);
  });

  test('a tier lasts until the next one starts', () {
    expect(Tier.of(1), Tier.pemula);
    expect(Tier.of(2), Tier.pemula);
    expect(Tier.of(3), Tier.perakit);
    expect(Tier.of(8), Tier.pembangun);
    expect(Tier.of(40), Tier.arsitek);
  });

  test('every rarity has a sticker, and every sticker its own name', () {
    expect({for (final s in Sticker.values) s.rarity}, {...Rarity.values});
    expect({for (final s in Sticker.values) s.title}, hasLength(21));
  });

  test('stickers open by learning', () async {
    final course = rewardCourse();
    final progress = await testStore();
    Set<Sticker> open() => {
      for (final s in Sticker.values)
        if (s.isOpen(course, progress)) s,
    };
    expect(open(), isEmpty);
    await progress.markDone('a/01-one');
    expect(open(), {Sticker.firstTile});
    await progress.claim('html-basics');
    // The box needed every lesson, so it also proves the class was finished.
    expect(open(), {Sticker.firstTile, Sticker.html, Sticker.htmlClass});
  });

  test('a class sticker needs every lesson, not a passed exam', () async {
    final course = rewardCourse();
    final progress = await testStore({'a/01-one', 'a/02-two'});
    await progress.passExam('html-basics');
    expect(Sticker.htmlClass.isOpen(course, progress), isFalse);
    for (final l in course.chapters.first.lessons) {
      await progress.markDone(l.id);
    }
    expect(Sticker.htmlClass.isOpen(course, progress), isTrue);
    expect(Sticker.profilePage.isOpen(course, progress), isFalse);
    expect(Sticker.cssClass.isOpen(course, progress), isFalse);
    await progress.markDone('html-basics/project');
    expect(Sticker.profilePage.isOpen(course, progress), isTrue);
    expect(Sticker.htmlClass.source(course), 'Tamat HTML dasar');
    expect(Sticker.profilePage.source(course), 'Mini proyek HTML dasar');
  });

  test('a photo counts only while its sticker is open', () async {
    final course = rewardCourse();
    final progress = await testStore();
    await progress.setPhoto('firstTile');
    expect(photoOf(course, progress), isNull);
    await progress.markDone('a/01-one');
    expect(photoOf(course, progress), Sticker.firstTile);
    await progress.setPhoto('unknown');
    expect(photoOf(course, progress), isNull);
  });
}
