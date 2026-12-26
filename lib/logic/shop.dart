import '../store/progress_store.dart';

enum ShopKind {
  sticker('Stiker'),
  theme('Tema editor'),
  frame('Bingkai foto');

  const ShopKind(this.title);

  final String title;
}

/// Everything sold for coins. The server keeps the same list, with the same
/// prices, and has the last word.
enum ShopItem {
  riak(ShopKind.sticker, 'Riak', 50),
  daun(ShopKind.sticker, 'Daun', 75),
  mercusuar(ShopKind.sticker, 'Mercusuar', 100),
  matahari(ShopKind.sticker, 'Matahari', 150),
  laut(ShopKind.theme, 'Laut', 150),
  senja(ShopKind.theme, 'Senja', 150),
  garis(ShopKind.frame, 'Garis', 100),
  ubin(ShopKind.frame, 'Ubin', 150),
  sinar(ShopKind.frame, 'Sinar', 200);

  const ShopItem(this.kind, this.title, this.price);

  final ShopKind kind;
  final String title;
  final int price;

  /// Its id on the server.
  String get id => '${kind.name}-$name';

  bool isOwned(ProgressStore progress) => progress.owns(id);

  bool isUsed(ProgressStore progress) => switch (kind) {
    ShopKind.sticker => isOwned(progress) && progress.photo == name,
    ShopKind.theme => progress.editorTheme == id,
    ShopKind.frame => frameOf(progress) == this,
  };

  /// Puts it to use, or takes it off again.
  Future<void> use(ProgressStore progress, {required bool on}) =>
      switch (kind) {
        ShopKind.sticker => progress.setPhoto(on ? name : null),
        ShopKind.theme => progress.setEditorTheme(on ? id : null),
        ShopKind.frame => progress.setFrame(on ? name : null),
      };
}

/// The frame around the profile photo; null when there is none.
ShopItem? frameOf(ProgressStore progress) => ShopItem.values
    .where(
      (i) =>
          i.kind == ShopKind.frame &&
          i.name == progress.frame &&
          i.isOwned(progress),
    )
    .firstOrNull;
