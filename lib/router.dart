import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'logic/access.dart';
import 'logic/content.dart';
import 'logic/sync.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lesson_done_screen.dart';
import 'screens/lesson_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/path_screen.dart';
import 'screens/placeholder_screen.dart';
import 'screens/settings_screen.dart';
import 'store/progress_store.dart';
import 'widgets/app_shell.dart';

GoRouter createRouter({
  String initialLocation = '/',
  required Course course,
  required ProgressStore progress,
  required AccountSync account,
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
            builder: (context, state) => HomeScreen(
              course: course,
              progress: progress,
              account: account,
            ),
          ),
          GoRoute(
            path: '/path',
            builder: (context, state) => PathScreen(
              course: course,
              progress: progress,
              account: account,
            ),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => SettingsScreen(account: account),
          ),
        ],
      ),
      GoRoute(
        path: '/lesson/:chapterId/:lessonId',
        redirect: (context, state) {
          final lesson = lessonOf(state);
          return lesson != null && needsLogin(course, lesson.id, account)
              ? Uri(
                  path: '/auth',
                  queryParameters: {'next': '/lesson/${lesson.id}'},
                ).toString()
              : null;
        },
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
                      repeat: state.uri.queryParameters['repeat'] == '1',
                      account: account,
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
      GoRoute(
        path: '/auth',
        redirect: (context, state) =>
            !account.available || (account.signedIn && !account.sessionEnded)
            ? '/settings'
            : null,
        builder: (context, state) => AuthScreen(
          account: account,
          next: state.uri.queryParameters['next'],
        ),
      ),
    ],
  );
}
