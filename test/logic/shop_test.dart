import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/editor_look.dart';
import 'package:kodelima/logic/shop.dart';
import 'package:kodelima/logic/stickers.dart';

import '../support/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Later migrations may add to the lists, so all of them are read.
  final sql = Directory('supabase/migrations')
      .listSync()
      .whereType<File>()
      .map((f) => f.readAsStringSync())
      .join('\n');

  test('the shop has the things and prices the server has', () {
    final sold = {
      for (final m in RegExp(
        r"\('((?:sticker|theme|frame)-\w+)', (\d+)\)",
      ).allMatches(sql))
        m[1]: int.parse(m[2]!),
    };
    expect({for (final i in ShopItem.values) i.id: i.price}, sold);
  });

  test('the server pays for every lesson, a mini project more', () async {
    final course = await loadCourse((p) => File(p).readAsString());
    final paid = {
      for (final m in RegExp(
        r"\('([\w-]+/[\w-]+)', (\d+), (\d+)\)",
      ).allMatches(sql))
        m[1]: (int.parse(m[2]!), int.parse(m[3]!)),
    };
    expect(paid, {
      for (final l in course.lessons) l.id: l.isProject ? (20, 40) : (5, 15),
    });
  });

  test('every sticker and theme in the shop has its counterpart', () {
    for (final item in ShopItem.values) {
      switch (item.kind) {
        case ShopKind.sticker:
          expect(
            Sticker.values.where((s) => s.shop == item).single.name,
            item.name,
            reason: 'the photo is saved by this name',
          );
        case ShopKind.theme:
          expect(EditorLook.of(item.id)?.themeName, item.title);
        // The profiles table takes nothing else.
        case ShopKind.frame:
          expect(item.name, matches(r'^[A-Za-z0-9]+$'));
      }
    }
  });

  test('a frame shows only once it is bought', () async {
    final progress = await testStore();
    await progress.setFrame('garis');
    expect(frameOf(progress), isNull);
    await progress.mergeCoins([
      (kind: 'purchase', ref: 'frame-garis', amount: -100),
    ]);
    expect(frameOf(progress), ShopItem.garis);
  });

  test('everything can be used and taken off', () async {
    final progress = await testStore();
    await progress.mergeCoins([
      for (final i in ShopItem.values)
        (kind: 'purchase', ref: i.id, amount: -i.price),
    ]);
    for (final item in ShopItem.values) {
      expect(item.isUsed(progress), isFalse);
      await item.use(progress, on: true);
      expect(item.isUsed(progress), isTrue, reason: item.id);
      await item.use(progress, on: false);
      expect(item.isUsed(progress), isFalse);
    }
  });
}
