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

/// Stickers for finishing a class, and for its mini project. Passing the exam
/// that skips a class brings neither.
enum ClassSticker {
  html('html-basics', 'HTML'),
  css('css-basics', 'CSS'),
  js('js-basics', 'JavaScript'),
  profilePage('html-basics', 'Halaman profil', project: true),
  landingPage('css-basics', 'Landing page', project: true),
  todoList('js-basics', 'To-do list', project: true);

  const ClassSticker(this.chapterId, this.title, {this.project = false});

  final String chapterId;
  final String title;
  final bool project;

  bool isOpen(Course course, ProgressStore progress) {
    if (project) return progress.isDone('$chapterId/project');
    // Its box needed every lesson too, so the sticker stays when the class gets
    // new ones later.
    if (progress.openedBoxes.contains(chapterId)) return true;
    final lessons = course.chapters
        .where((c) => c.id == chapterId)
        .expand((c) => c.lessons);
    return lessons.isNotEmpty && lessons.every((l) => progress.isDone(l.id));
  }
}

String _classTitle(Course course, String id) =>
    course.chapters.where((c) => c.id == id).firstOrNull?.title ?? 'kelas';

/// Every sticker there is. Each opens by learning or for coins, never by chance
/// or for money, and the Mythic ones only by learning.
enum Sticker {
  firstTile(Rarity.common),
  html(Rarity.common, box: Reward.html),
  htmlClass(Rarity.common, finished: ClassSticker.html),
  profilePage(Rarity.common, finished: ClassSticker.profilePage),
  riak(Rarity.common, shop: ShopItem.riak),
  week(Rarity.uncommon, streak: StreakSticker.week),
  perakit(Rarity.uncommon, tier: Tier.perakit),
  css(Rarity.uncommon, box: Reward.css),
  cssClass(Rarity.uncommon, finished: ClassSticker.css),
  landingPage(Rarity.uncommon, finished: ClassSticker.landingPage),
  daun(Rarity.uncommon, shop: ShopItem.daun),
  js(Rarity.rare, box: Reward.js),
  jsClass(Rarity.rare, finished: ClassSticker.js),
  todoList(Rarity.rare, finished: ClassSticker.todoList),
  perajin(Rarity.rare, tier: Tier.perajin),
  mercusuar(Rarity.rare, shop: ShopItem.mercusuar),
  month(Rarity.epic, streak: StreakSticker.month),
  pembangun(Rarity.epic, tier: Tier.pembangun),
  matahari(Rarity.epic, shop: ShopItem.matahari),
  hundred(Rarity.mythic, streak: StreakSticker.hundred),
  arsitek(Rarity.mythic, tier: Tier.arsitek);

  const Sticker(
    this.rarity, {
    this.box,
    this.finished,
    this.streak,
    this.tier,
    this.shop,
  });

  final Rarity rarity;

  /// Where it comes from; the first tile has none of these.
  final Reward? box;
  final ClassSticker? finished;
  final StreakSticker? streak;
  final Tier? tier;
  final ShopItem? shop;

  String get title =>
      box?.stickerName ??
      finished?.title ??
      streak?.stickerName ??
      tier?.title ??
      shop?.title ??
      'Ubin pertama';

  bool isOpen(Course course, ProgressStore progress) => switch (this) {
    Sticker(:final box?) => progress.openedBoxes.contains(box.chapterId),
    Sticker(:final finished?) => finished.isOpen(course, progress),
    Sticker(:final streak?) => progress.bestStreak >= streak.days,
    Sticker(:final tier?) => levelOf(totalXp(course, progress)) >= tier.level,
    Sticker(:final shop?) => shop.isOwned(progress),
    _ => progress.done.isNotEmpty,
  };

  /// What opens it, the same words before and after.
  String source(Course course) => switch (this) {
    Sticker(:final box?) => 'Kotak ${_classTitle(course, box.chapterId)}',
    Sticker(:final finished?) =>
      '${finished.project ? 'Mini proyek' : 'Tamat'} '
          '${_classTitle(course, finished.chapterId)}',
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
