import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'logic/content.dart';
import 'screens/home_screen.dart';
import 'screens/lesson_done_screen.dart';
import 'screens/lesson_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/placeholder_screen.dart';
import 'store/progress_store.dart';
import 'widgets/app_shell.dart';

GoRouter createRouter({
  String initialLocation = '/',
  required Course course,
  required ProgressStore progress,
}) {
  Lesson? lessonOf(GoRouterState s) => course.lessonById(
    '${s.pathParameters['chapterId']}/${s.pathParameters['lessonId']}',
  );

  GoRoute page(String path, String Function(GoRouterState) title) => GoRoute(
    path: path,
    builder: (context, state) => PlaceholderScreen(title: title(state)),
  );

  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) =>
                HomeScreen(course: course, progress: progress),
          ),
          page('/path', (_) => 'Peta jalur'),
          page('/settings', (_) => 'Pengaturan'),
        ],
      ),
      GoRoute(
        path: '/lesson/:chapterId/:lessonId',
        builder: (context, state) {
          final lesson = lessonOf(state);
          return lesson == null
              ? const NotFoundScreen()
              : LessonScreen(
                  key: ValueKey(lesson.id),
                  lesson: lesson,
                  progress: progress,
                );
        },
        routes: [
          GoRoute(
            path: 'done',
            builder: (context, state) {
              final lesson = lessonOf(state);
              return lesson == null
                  ? const NotFoundScreen()
                  : LessonDoneScreen(
                      lesson: lesson,
                      next: course.nextAfter(lesson.id),
                    );
            },
          ),
        ],
      ),
      page(
        '/project/:chapterId',
        (s) => 'Mini proyek ${s.pathParameters['chapterId']}',
      ),
      page('/reward/:chapterId', (_) => 'Kotak hadiah'),
      page('/auth', (_) => 'Masuk'),
    ],
  );
}
