import '../store/progress_store.dart' show maxShownStickers;
import 'content.dart';
import 'learner.dart';
import 'stickers.dart';

/// Where the learner is heading. The names are also what the account keeps.
enum Role {
  frontend('Calon front end'),
  backend('Calon back end'),
  fullstack('Calon full stack'),
  design('Calon desainer UI/UX'),
  exploring('Masih cari arah');

  const Role(this.title);

  final String title;

  /// Null for none, or for one from a newer app.
  static Role? of(String? name) =>
      values.where((r) => r.name == name).firstOrNull;
}

/// The stickers chosen for the profile, as far as they are open.
List<Sticker> shownStickers(Course course, Learner who) => [
  for (final name in who.about.stickers.split(','))
    ...Sticker.values.where((s) => s.name == name && s.isOpen(course, who)),
].take(maxShownStickers).toList();
