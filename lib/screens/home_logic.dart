import '../logic/content.dart';

String chapterStatus(Chapter c, Set<String> done) {
  if (c.lessons.isEmpty) return 'Segera hadir';
  final n = c.lessons.where((l) => done.contains(l.id)).length;
  if (n == 0) return 'Belum mulai';
  if (n == c.lessons.length) return 'Selesai';
  return '$n dari ${c.lessons.length} selesai';
}

int totalXp(Course c, Set<String> done) =>
    c.lessons.where((l) => done.contains(l.id)).fold(0, (sum, l) => sum + l.xp);
