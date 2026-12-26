import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/logic/photo.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/supabase/backend.dart';
import 'package:kodelima/supabase/forum_backend.dart';
import 'package:kodelima/widgets/forum_parts.dart';
import 'package:kodelima/widgets/sandbox_preview.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_backend.dart';
import '../support/fake_sandbox.dart';
import '../support/fixtures.dart';
import '../support/photo.dart';

Future<Never> _noGallery() async => throw UnsupportedError('no gallery');

void main() {
  const asked = 'Bedanya strong sama b apa sih?';
  late FakeBackend backend;
  late ProgressStore store;

  setUp(() => backend = FakeBackend(userId: 'a'));

  Future<void> open(
    WidgetTester tester,
    String url, {
    bool signedIn = true,
    bool filled = true,
    Set<String> done = const {},
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    if (filled) backend.forum.fill();
    store = await testStore(done);
    if (signedIn) {
      await store.adopt('a');
    } else {
      backend.userId = null;
    }
    await pumpApp(
      tester,
      url,
      course: projectCourse(),
      progress: store,
      account: AccountSync(store, backend: backend, xpOf: (_) => 10),
      size: size,
      textScale: textScale,
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('getting in', () {
    testWidgets('a guest is asked to sign in, and sees nothing', (
      tester,
    ) async {
      await open(tester, '/forum', signedIn: false);
      expect(find.byType(Bubble), findsNothing);
      await tap(tester, find.text('Masuk ke akun'));
      expect(find.byType(TextField), findsWidgets);
    });

    testWidgets('someone new agrees to the rules and picks a name', (
      tester,
    ) async {
      await open(tester, '/forum', filled: false);
      expect(find.byType(Composer), findsNothing);
      await tester.enterText(find.byType(TextField), 'Ra Ni_7');
      await tap(tester, find.text('Masuk forum'));
      expect(find.text('Centang dulu persetujuannya.'), findsOneWidget);
      expect(backend.forum.member, isNull);
      await tap(tester, find.byType(Checkbox));
      await tap(tester, find.text('Masuk forum'));
      expect(backend.forum.member!.name, 'rani_7');
      expect(find.byType(Composer), findsOneWidget);
    });

    testWidgets('a name that is short, taken or kept is explained', (
      tester,
    ) async {
      backend.forum.add('budi99', 'Halo');
      await open(tester, '/forum', filled: false);
      await tap(tester, find.byType(Checkbox));
      for (final (name, error) in [
        ('ab', 'Pakai 3 sampai 20 huruf, angka, atau garis bawah'),
        ('budi99', 'Nama itu sudah dipakai orang lain'),
        ('admin', 'Nama itu nggak bisa dipakai. Coba yang lain'),
      ]) {
        await tester.enterText(find.byType(TextField), name);
        await tap(tester, find.text('Masuk forum'));
        expect(find.text(error), findsOneWidget);
      }
      expect(backend.forum.member, isNull);
    });

    testWidgets('without internet it can be tried again', (tester) async {
      backend.failWith = BackendError.offline;
      await open(tester, '/forum');
      backend.failWith = null;
      await tap(tester, find.text('Coba lagi'));
      expect(find.byType(Composer), findsOneWidget);
    });

    testWidgets('a build without a server has no way in', (tester) async {
      await pumpApp(tester, '/');
      expect(find.byTooltip('Forum'), findsNothing);
      expect(find.text('Tanya'), findsNothing);
    });
  });

  testWidgets('a question in the chat opens its page, where one replies', (
    tester,
  ) async {
    await open(tester, '/');
    await tap(tester, find.byTooltip('Forum'));
    await tap(tester, find.text(asked));
    expect(find.text('Pertanyaan'), findsOneWidget);
    expect(find.text('Belum dibalas'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Coba cek MDN ');
    await tester.pump();
    await tap(tester, find.byTooltip('Kirim'));
    expect(find.text('Coba cek MDN'), findsOneWidget);
    expect(find.text('1 balasan'), findsOneWidget);
    await tap(tester, find.byTooltip('Kembali'));
    expect(
      find.descendant(
        of: find.widgetWithText(QuestionCard, asked),
        matching: find.textContaining('1 balasan'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a message stays in its field until it is sent', (tester) async {
    await open(tester, '/forum');
    await tester.enterText(find.byType(TextField), 'Halo semua');
    await tester.pump();
    backend.failWith = BackendError.offline;
    // Not scrolled into view: that would swipe to the next part.
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nggak ada internet'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Halo semua'), findsOneWidget);
    backend.failWith = null;
    final hold = backend.forum.holdWrite = Completer();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pump();
    expect(find.byTooltip('Mengirim'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Halo semua'), findsNothing);
    expect(find.widgetWithText(Bubble, 'Halo semua'), findsOneWidget);
  });

  testWidgets('what others write appears by itself', (tester) async {
    await open(tester, '/forum');
    backend.forum.add('dimas_k', 'Pesan baru');
    await tester.pumpAndSettle();
    expect(find.text('Pesan baru'), findsOneWidget);
  });

  testWidgets('older posts come when asked for', (tester) async {
    for (var i = 0; i < 40; i++) {
      backend.forum.add('budi99', 'Pesan $i');
    }
    backend.forum.member = (
      name: 'kamu',
      canWrite: true,
      news: false,
      isPrivate: false,
    );
    await open(tester, '/forum', filled: false);
    await tester.scrollUntilVisible(
      find.text('Lihat yang lebih lama'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, find.text('Lihat yang lebih lama'));
    expect(find.text('Pesan 9'), findsOneWidget);
  });

  testWidgets('asking picks a class, and the list can show one class', (
    tester,
  ) async {
    await open(tester, '/forum?part=question');
    await tap(tester, find.text('Semua kelas'));
    await tap(tester, find.text('Bab A'));
    expect(find.byType(QuestionCard), findsNothing);
    await tap(tester, find.text('Tulis pertanyaan'));
    await tester.enterText(find.byType(TextField), 'Kenapa begini?');
    await tester.pump();
    await tap(tester, find.text('Kirim pertanyaan'));
    expect(find.widgetWithText(QuestionCard, 'Kenapa begini?'), findsOneWidget);
    expect(backend.forum.posts.last.classId, 'a');
  });

  testWidgets('leaving a written question asks first', (tester) async {
    await open(tester, '/forum?part=question');
    await tap(tester, find.text('Tulis pertanyaan'));
    await tap(tester, find.text('Bab A'));
    await tester.enterText(find.byType(TextField), 'Kenapa begini?');
    await tester.pump();
    await tap(tester, find.byTooltip('Tutup'));
    expect(find.text('Buang tulisan ini?'), findsOneWidget);
  });

  group('a photo with a question', () {
    tearDown(() => pickPhoto = _noGallery);

    Future<void> openWriter(WidgetTester tester) async {
      await open(tester, '/forum?part=question');
      await tap(tester, find.text('Tulis pertanyaan'));
      await tap(tester, find.text('Bab A'));
    }

    testWidgets('can be added, taken off, and is sent along', (tester) async {
      pickPhoto = () async => testPhoto;
      await openWriter(tester);
      expect(find.textContaining('wajah atau data pribadi'), findsOneWidget);
      await tap(tester, find.text('Tambah foto'));
      await tap(tester, find.byTooltip('Lepas foto'));
      expect(find.byTooltip('Lepas foto'), findsNothing);
      await tap(tester, find.text('Tambah foto'));
      await tester.enterText(find.byType(TextField), 'Kenapa begini?');
      await tap(tester, find.text('Kirim pertanyaan'));
      expect(backend.forum.posts.last.body, 'Kenapa begini?');
      expect(
        backend.forum.pictures[backend.forum.posts.last.picture],
        testPhoto,
      );
      await tap(tester, find.text('Kenapa begini?'));
      final photo = find.bySemanticsLabel(RegExp('^Foto dari penanya'));
      await tester.runAsync(
        () => precacheImage(MemoryImage(testPhoto), tester.element(photo)),
      );
      await tester.pumpAndSettle();
      await tap(tester, photo);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tap(tester, find.byTooltip('Tutup'));
      expect(find.byType(InteractiveViewer), findsNothing);
    });

    testWidgets('one that cannot be read is explained', (tester) async {
      pickPhoto = () async => throw const FormatException();
      await openWriter(tester);
      await tap(tester, find.text('Tambah foto'));
      expect(find.textContaining('nggak bisa dibaca'), findsOneWidget);
      expect(find.text('Tambah foto'), findsOneWidget);
    });

    testWidgets('one that does not arrive can be asked for again', (
      tester,
    ) async {
      backend.forum.fill();
      final post = backend.forum.add(
        'budi99',
        'Kenapa begini?',
        kind: PostKind.question,
        classId: 'html-basics',
        picture: 'late.jpg',
      );
      await open(tester, '/forum/post/${post.id}', filled: false);
      expect(find.text('Fotonya gagal dimuat.'), findsOneWidget);
      backend.forum.pictures['late.jpg'] = testPhoto;
      await tap(tester, find.text('Coba lagi'));
      expect(find.text('Fotonya gagal dimuat.'), findsNothing);
    });
  });

  group('asking from a lesson', () {
    testWidgets('sends the lesson, the step and the code along', (
      tester,
    ) async {
      FakeSandbox.install();
      await open(tester, '/lesson/a/project', done: {'a/01-one', 'a/02-two'});
      final code = tester.widget<EditableText>(find.byType(EditableText).first);
      code.controller.text = '<h1>Kodeku</h1>';
      await tester.pump();
      await tap(tester, find.byTooltip('Tanya di forum'));
      expect(find.text('Mini proyek: Kartu'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Kok gini?');
      await tester.pump();
      await tap(tester, find.text('Kirim pertanyaan'));
      final sent = backend.forum.posts.last;
      expect(
        (sent.body, sent.classId, sent.lessonId, sent.step, sent.code),
        ('Kok gini?', 'a', 'a/project', 1, '<h1>Kodeku</h1>'),
      );
      await tap(tester, find.text('Balik ke pelajaran'));
      expect(find.textContaining('Kodeku'), findsWidgets);
    });

    testWidgets('the code can stay behind, and leaving asks first', (
      tester,
    ) async {
      FakeSandbox.install();
      await open(tester, '/lesson/a/project', done: {'a/01-one', 'a/02-two'});
      await tap(tester, find.byTooltip('Tanya di forum'));
      await tester.enterText(find.byType(TextField), 'Kok gini?');
      await tester.pump();
      await tap(tester, find.byTooltip('Kembali'));
      expect(find.text('Buang tulisan ini?'), findsOneWidget);
      await tap(tester, find.text('Batal'));
      await tap(tester, find.text('Kirim kodeku juga'));
      await tap(tester, find.text('Kirim pertanyaan'));
      expect(backend.forum.posts.last.body, 'Kok gini?');
      expect(backend.forum.posts.last.code, isNull);
    });

    testWidgets('the question leads back to the lesson', (tester) async {
      final asked = backend.forum.add(
        'budi99',
        'Bingung',
        kind: PostKind.question,
        classId: 'a',
        lessonId: 'a/01-one',
        step: 2,
      );
      await open(tester, '/forum/post/${asked.id}');
      await tap(tester, find.text('Buka pelajarannya, langkah 2'));
      expect(find.text('Lanjut'), findsOneWidget);
    });
  });

  group("someone's profile", () {
    testWidgets('opens from the photo, without stickers they did not earn', (
      tester,
    ) async {
      await open(tester, '/forum');
      // Not ensureVisible: that would swipe the parts.
      await tester.tap(find.bySemanticsLabel('Profil sinta_b').first);
      await tester.pumpAndSettle();
      expect(find.text('Calon front end'), findsOneWidget);
      expect(find.text('9 hari'), findsOneWidget);
      expect(find.text('Perakit'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Stiker: Ubin pertama, Seminggu'),
        findsOneWidget,
      );
      expect(find.text('Bab A'), findsOneWidget);
      expect(find.text('Ubah profil'), findsNothing);
      expect(find.text('Senin'), findsNothing);
    });

    testWidgets('they can be reported and blocked there', (tester) async {
      await open(tester, '/forum/person/sinta_b');
      await tap(tester, find.byTooltip('Pilihan'));
      await tap(tester, find.text('Laporkan sinta_b'));
      await tap(tester, find.text('Lainnya'));
      await tap(tester, find.text('Kirim laporan'));
      expect(backend.forum.reports, [(ForumReason.other, 'sinta_b')]);
      await tap(tester, find.text('Balik ke forum'));
      await tap(tester, find.byTooltip('Pilihan'));
      await tap(tester, find.text('Blokir sinta_b'));
      await tap(tester, find.text('Blokir'));
      expect(backend.forum.blockedNames, {'sinta_b'});
      expect(find.byType(Composer), findsOneWidget);
    });

    testWidgets("one's own has nothing to report", (tester) async {
      await open(tester, '/forum/person/kamu');
      expect(find.text('Pencapaian'), findsOneWidget);
      expect(find.byTooltip('Pilihan'), findsNothing);
    });

    testWidgets('a name nobody has is explained', (tester) async {
      await open(tester, '/forum/person/siapa_ya');
      expect(find.textContaining('Profil ini nggak ada'), findsOneWidget);
    });
  });

  testWidgets('only the asker marks the reply that helped', (tester) async {
    backend.forum.fill();
    final mine = backend.forum.add(
      'kamu',
      'Punyaku',
      kind: PostKind.question,
      classId: 'a',
    );
    backend.forum.answer(mine, 'dimas_k', 'Begini');
    await open(tester, '/forum/post/${mine.id}', filled: false);
    await tap(tester, find.text('Ini membantu'));
    expect(find.text('Batalkan tanda membantu'), findsOneWidget);
    await tap(tester, find.text('Batalkan tanda membantu'));
    expect(find.text('Ini membantu'), findsOneWidget);
  });

  group('projects', () {
    testWidgets('a project runs and shows its code', (tester) async {
      FakeSandbox.install();
      backend.forum.member = (
        name: 'kamu',
        canWrite: true,
        news: false,
        isPrivate: false,
      );
      backend.forum.add(
        'sinta_b',
        'Kartuku',
        kind: PostKind.project,
        classId: 'a',
        code: '<h1>Halo, aku Sinta</h1>',
      );
      await open(tester, '/forum?part=project', filled: false);
      await tap(tester, find.text('Kartuku'));
      expect(find.byType(SandboxPreview), findsOneWidget);
      await tap(tester, find.text('Lihat kodenya'));
      expect(find.textContaining('Halo, aku Sinta'), findsOneWidget);
    });

    testWidgets('one shows the code written on this phone', (tester) async {
      await open(
        tester,
        '/forum?part=project',
        done: {'a/01-one', 'a/project'},
      );
      await tap(tester, find.text('Pamerkan project'));
      expect(
        find.textContaining('kodenya nggak ada di HP ini'),
        findsOneWidget,
      );
      await tap(tester, find.byTooltip('Tutup'));
      await store.saveDraft('a/project', '<h1>Punyaku</h1>');
      await tap(tester, find.text('Pamerkan project'));
      await tap(tester, find.text('Mini proyek: Kartu'));
      await tester.enterText(find.byType(TextField), 'Lihat ini');
      await tester.pump();
      await tap(tester, find.text('Pamerkan project').last);
      expect(backend.forum.posts.last.code, '<h1>Punyaku</h1>');
      expect(find.text('Lihat ini'), findsOneWidget);
    });
  });

  group('keeping it safe', () {
    testWidgets('a text can be reported', (tester) async {
      await open(tester, '/forum');
      await tap(tester, find.text('Ternyata seru juga ngatur warna.'));
      await tap(tester, find.text('Laporkan tulisan ini'));
      await tap(tester, find.text('Kasar atau menghina'));
      await tap(tester, find.text('Kirim laporan'));
      expect(backend.forum.reports, [
        (ForumReason.rude, 'Ternyata seru juga ngatur warna.'),
      ]);
      expect(find.textContaining('sudah terkirim'), findsOneWidget);
    });

    testWidgets('blocking hides a person, and can be undone', (tester) async {
      await open(tester, '/forum');
      await tap(tester, find.text('Ternyata seru juga ngatur warna.'));
      await tap(tester, find.text('Blokir sinta_b'));
      await tap(tester, find.text('Blokir'));
      expect(find.text('Ternyata seru juga ngatur warna.'), findsNothing);
      await open(tester, '/settings/visibility', filled: false);
      await tap(tester, find.text('Buka blokir'));
      expect(find.text('Belum ada.'), findsOneWidget);
      expect(backend.forum.blockedNames, isEmpty);
    });

    testWidgets('a private account is chosen in Pengaturan', (tester) async {
      await open(tester, '/settings');
      expect(find.text('Akun publik'), findsOneWidget);
      await tap(tester, find.text('Visibilitas'));
      await tap(tester, find.text('Akun privat'));
      expect(backend.forum.member!.isPrivate, isTrue);
      backend.failWith = BackendError.offline;
      await tap(tester, find.text('Akun privat'));
      expect(find.textContaining('Nggak ada internet'), findsWidgets);
      final toggle = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(toggle.value, isTrue);
    });

    testWidgets('a private profile shows no more than name and photo', (
      tester,
    ) async {
      backend.forum.people['budi99'] = const ForumMember(
        name: 'budi99',
        isPrivate: true,
      );
      await open(tester, '/forum/person/budi99');
      expect(find.text('Akun ini privat.'), findsOneWidget);
      expect(find.text('Pencapaian'), findsNothing);
      expect(find.byTooltip('Pilihan'), findsOneWidget);
    });

    testWidgets('Visibilitas leads those outside the forum to it', (
      tester,
    ) async {
      await open(tester, '/settings/visibility', filled: false);
      expect(find.byType(SwitchListTile), findsNothing);
      await tap(tester, find.text('Buka forum'));
      expect(find.text('Masuk forum'), findsOneWidget);
    });

    testWidgets('one deletes what one wrote, after a question', (tester) async {
      await open(tester, '/forum');
      await tap(tester, find.text('Aku masih di HTML. Nyusul ya!'));
      expect(find.textContaining('Laporkan'), findsNothing);
      await tap(tester, find.text('Hapus tulisan ini'));
      await tap(tester, find.text('Hapus'));
      expect(find.text('Aku masih di HTML. Nyusul ya!'), findsNothing);
    });

    testWidgets('a question that is gone says so', (tester) async {
      await open(tester, '/forum/post/999');
      expect(find.textContaining('sudah nggak ada'), findsOneWidget);
    });

    testWidgets('someone who may not write still reads', (tester) async {
      backend.forum.fill();
      backend.forum.member = (
        name: 'kamu',
        canWrite: false,
        news: false,
        isPrivate: false,
      );
      await open(tester, '/forum', filled: false);
      expect(find.byType(Bubble), findsWidgets);
      expect(find.byType(Composer), findsNothing);
      expect(find.textContaining('Izin menulismu dicabut'), findsOneWidget);
    });
  });

  testWidgets('Beranda tells of a reply until the forum was opened', (
    tester,
  ) async {
    backend.forum.fill();
    backend.forum.member = (
      name: 'kamu',
      canWrite: true,
      news: true,
      isPrivate: false,
    );
    await open(tester, '/', filled: false);
    await tap(tester, find.text('Ada balasan baru di forum'));
    await tap(tester, find.byTooltip('Kembali'));
    expect(find.text('Ada balasan baru di forum'), findsNothing);
    expect(find.byTooltip('Forum'), findsOneWidget);
  });

  for (final part in PostKind.values) {
    testWidgets('$part fits a small screen with large text', (tester) async {
      await open(
        tester,
        '/forum?part=${part.name}',
        size: const Size(320, 480),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
