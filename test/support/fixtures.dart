import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:kodelima/logic/content.dart';
import 'package:kodelima/logic/reminder.dart';
import 'package:kodelima/logic/sync.dart';
import 'package:kodelima/router.dart';
import 'package:kodelima/store/app_theme_store.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:kodelima/theme/app_theme.dart';
import 'package:kodelima/theme/palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Lesson _lesson(String id, String title, {String? questionCode}) => Lesson(
  id: id,
  title: title,
  icon: Icons.code,
  minutes: 3,
  xp: 10,
  steps: [
    const ExplainStep('Penjelasan **singkat**.', '<p>hi</p>'),
    MultipleChoiceStep(
      id: 'q1',
      prompt: 'Pilih yang benar?',
      hints: const ['Petunjuk'],
      choices: const [Choice('x', 'Salah'), Choice('y', 'Benar')],
      answerId: 'y',
      code: questionCode,
    ),
  ],
);

const _soon = <SoonClass>[
  (title: 'React', icon: Icons.widgets_outlined, description: 'Komponen'),
];

/// [chapters] in one roadmap, with another still to come.
Course courseOf(List<Chapter> chapters, {List<Chapter> added = const []}) =>
    Course(
      chapters,
      added: added,
      roadmaps: [
        Roadmap(
          title: 'Fullstack',
          description: 'Web utuh',
          sections: [
            (title: 'Dasar web', chapters: chapters, soon: _soon),
            const (title: 'Server', chapters: [], soon: []),
          ],
        ),
        const Roadmap(title: 'Frontend', description: 'Tampilan', sections: []),
      ],
      soon: _soon,
    );

Course testCourse({bool secondChapter = false}) => courseOf([
  Chapter(
    id: 'a',
    title: 'Bab A',
    icon: Icons.code,
    description: 'Desc',
    miniProject: 'Proyek',
    lessons: [
      _lesson('a/01-one', 'Pelajaran satu'),
      _lesson('a/02-two', 'Pelajaran dua', questionCode: '<h1>Hai</h1>'),
      const Lesson(
        id: 'a/03-three',
        title: 'Pelajaran tiga',
        icon: Icons.code,
        minutes: 3,
        xp: 10,
        steps: [
          ParsonsStep(
            id: 'p1',
            prompt: 'Susun paragrafnya?',
            hints: ['Mulai dari tag pembuka.', 'Tag penutup di akhir.'],
            lines: [
              ParsonsLine('a', '<p>'),
              ParsonsLine('b', 'Halo'),
              ParsonsLine('c', '</p>'),
              ParsonsLine('d', '<h1>'),
            ],
            solutions: [
              ['a', 'b', 'c'],
            ],
          ),
          FillBlankStep(
            id: 'f1',
            prompt: 'Lengkapi tagnya?',
            hints: ['Pembuka dan penutup harus sama.'],
            template: '<___>Halo</___>',
            tokens: ['h1', 'p'],
            accepted: [
              ['h1', 'h1'],
              ['p', 'p'],
            ],
          ),
        ],
      ),
    ],
  ),
  Chapter(
    id: 'b',
    title: 'Bab B',
    icon: Icons.code,
    description: 'Desc',
    miniProject: 'Proyek',
    lessons: [if (secondChapter) _lesson('b/01-next', 'Bab dua, satu')],
  ),
]);

/// A class with one lesson and a mini project.
Course projectCourse() => courseOf([
  Chapter(
    id: 'a',
    title: 'Bab A',
    icon: Icons.code,
    description: 'Desc',
    miniProject: 'Kartu',
    lessons: [
      _lesson('a/01-one', 'Pelajaran satu'),
      const Lesson(
        id: 'a/project',
        title: 'Mini proyek: Kartu',
        icon: Icons.handyman_outlined,
        minutes: 15,
        xp: 50,
        steps: [
          CodeEditStep(
            id: 'q1',
            prompt: 'Buat kartu.',
            hints: ['Mulai dari judul.'],
            language: 'html',
            starter: '<h1></h1>',
            solution: '<h1>Hai</h1>',
            checks: [
              Check(
                kind: 'textNotEmpty',
                label: 'Satu judul',
                message: 'Belum ada judul',
                args: {'selector': 'h1'},
              ),
            ],
          ),
        ],
      ),
    ],
  ),
]);

/// [testCourse] with a first chapter that has a reward box.
Course rewardCourse() {
  final course = testCourse();
  return courseOf([
    Chapter(
      id: 'html-basics',
      title: 'HTML dasar',
      icon: Icons.code,
      description: 'Desc',
      miniProject: 'Proyek',
      lessons: course.chapters.first.lessons,
    ),
    course.chapters.last,
  ]);
}

Future<ProgressStore> testStore([Set<String> done = const {}]) async {
  SharedPreferences.setMockInitialValues({
    'completed_lessons_v1': done.toList(),
  });
  return ProgressStore.load();
}

Future<void> pumpApp(
  WidgetTester tester,
  String url, {
  Course? course,
  ProgressStore? progress,
  AccountSync? account,
  Reminders? reminders,
  AppTheme? appTheme,
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeMode mode = ThemeMode.light,
  double keyboard = 0,
  bool reduceMotion = false,
  bool swipeTabs = true,
  bool roadmapChosen = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = progress ?? await testStore();
  if (roadmapChosen) await store.setRoadmap('Fullstack');
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        viewInsets: EdgeInsets.only(bottom: keyboard),
        disableAnimations: reduceMotion,
      ),
      child: MaterialApp.router(
        theme: buildTheme(Palette.light, Brightness.light),
        darkTheme: buildTheme(Palette.dark, Brightness.dark),
        themeMode: mode,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('id')],
        routerConfig: createRouter(
          initialLocation: url,
          course: course ?? testCourse(),
          progress: store,
          account: account ?? AccountSync(store, xpOf: (_) => 10),
          reminders: reminders,
          appTheme: appTheme ?? AppTheme(),
          swipeTabs: swipeTabs,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double fontSizeOf(WidgetTester tester, Finder text) =>
    tester.renderObject<RenderParagraph>(text).text.style!.fontSize!;

/// Closes the open lesson, and says yes to the question that follows.
Future<void> leaveLesson(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Tutup'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Keluar'));
  await tester.pumpAndSettle();
}

/// A bottom menu button. Tapping its text misses: only the open tab shows it.
Finder navTab(String label) =>
    find.widgetWithText(NavigationDestination, label);
