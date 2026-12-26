import '../store/progress_store.dart';
import 'content.dart';
import 'rewards.dart';
import 'shop.dart';

/// The names a learner's level goes by, from the level on which each starts.
enum Tier {
  pemula('Pemula', 1),
  perakit('Perakit', 3),
  perajin('Perajin', 5),
  pembangun('Pembangun', 7),
  arsitek('Arsitek', 9);

  const Tier(this.title, this.level);

  final String title;
  final int level;

  static Tier of(int level) => values.lastWhere((t) => level >= t.level);
}

/// The XP on which [level] starts: 0, 20, 50, 90, 140... Each level takes ten
/// more than the one before.
int xpForLevel(int level) => 5 * (level - 1) * (level + 2);

int levelOf(int xp) {
  var level = 1;
  while (xp >= xpForLevel(level + 1)) {
    level++;
  }
  return level;
}

enum Rarity {
  common('Common'),
  uncommon('Uncommon'),
  rare('Rare'),
  epic('Epic'),
  mythic('Mythic');

  const Rarity(this.title);

  final String title;
}

/// Every sticker there is. Each opens by learning or for coins, never by chance
/// or for money, and the Mythic ones only by learning.
enum Sticker {
  firstTile(Rarity.common),
  html(Rarity.common, box: Reward.html),
  riak(Rarity.common, shop: ShopItem.riak),
  week(Rarity.uncommon, streak: StreakSticker.week),
  perakit(Rarity.uncommon, tier: Tier.perakit),
  css(Rarity.uncommon, box: Reward.css),
  daun(Rarity.uncommon, shop: ShopItem.daun),
  js(Rarity.rare, box: Reward.js),
  perajin(Rarity.rare, tier: Tier.perajin),
  mercusuar(Rarity.rare, shop: ShopItem.mercusuar),
  month(Rarity.epic, streak: StreakSticker.month),
  pembangun(Rarity.epic, tier: Tier.pembangun),
  matahari(Rarity.epic, shop: ShopItem.matahari),
  hundred(Rarity.mythic, streak: StreakSticker.hundred),
  arsitek(Rarity.mythic, tier: Tier.arsitek);

  const Sticker(this.rarity, {this.box, this.streak, this.tier, this.shop});

  final Rarity rarity;

  /// Where it comes from; the first tile has none of these.
  final Reward? box;
  final StreakSticker? streak;
  final Tier? tier;
  final ShopItem? shop;

  String get title =>
      box?.stickerName ??
      streak?.stickerName ??
      tier?.title ??
      shop?.title ??
      'Ubin pertama';

  bool isOpen(Course course, ProgressStore progress) => switch (this) {
    Sticker(:final box?) => progress.openedBoxes.contains(box.chapterId),
    Sticker(:final streak?) => progress.bestStreak >= streak.days,
    Sticker(:final tier?) => levelOf(totalXp(course, progress)) >= tier.level,
    Sticker(:final shop?) => shop.isOwned(progress),
    _ => progress.done.isNotEmpty,
  };

  /// What opens it, the same words before and after.
  String source(Course course) => switch (this) {
    Sticker(:final box?) =>
      'Kotak ${course.chapters.where((c) => c.id == box.chapterId).firstOrNull?.title ?? 'kelas'}',
    Sticker(:final streak?) => 'Streak ${streak.days} hari',
    Sticker(:final tier?) => 'Level ${tier.level}',
    Sticker(:final shop?) => 'Toko, ${shop.price} keping',
    _ => 'Pelajaran pertama selesai',
  };
}

/// The sticker used as profile photo; null when there is none.
Sticker? photoOf(Course course, ProgressStore progress) => Sticker.values
    .where((s) => s.name == progress.photo && s.isOpen(course, progress))
    .firstOrNull;
