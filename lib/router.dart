import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'logic/access.dart';
import 'logic/content.dart';
import 'logic/forum.dart';
import 'logic/reminder.dart';
import 'logic/rewards.dart';
import 'logic/sync.dart';
import 'screens/auth_screen.dart';
import 'screens/change_email_screen.dart';
import 'screens/class_done_screen.dart';
import 'screens/class_screen.dart';
import 'screens/classes_screen.dart';
import 'screens/exam_screen.dart';
import 'screens/forum_ask_screen.dart';
import 'screens/forum_member_screen.dart';
import 'screens/forum_post_screen.dart';
import 'screens/forum_screen.dart';
import 'screens/home_logic.dart';
import 'screens/home_screen.dart';
import 'screens/lesson_done_screen.dart';
import 'screens/lesson_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/password_screen.dart';
import 'screens/path_screen.dart';
import 'screens/profile_edit_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reward_screen.dart';
import 'screens/rewards_screen.dart';
import 'screens/settings_account_screen.dart';
import 'screens/settings_display_screen.dart';
import 'screens/settings_learning_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/settings_visibility_screen.dart';
import 'screens/stickers_screen.dart';
import 'store/app_theme_store.dart';
import 'store/progress_store.dart';
import 'supabase/forum_backend.dart';
import 'theme/motion.dart';
import 'widgets/app_shell.dart';
import 'widgets/swipe_tabs.dart';

GoRouter createRouter({
  String initialLocation = '/',
  required Course course,
  required ProgressStore progress,
  required AccountSync account,
  required AppTheme appTheme,
  Reminders? reminders,
  // The web keeps its plain tabs until its own layout is designed.
  bool swipeTabs = !kIsWeb,
}) {
  Lesson? lessonOf(GoRouterState s) => course.lessonById(
    '${s.pathParameters['chapterId']}/${s.pathParameters['lessonId']}',
  );

  Chapter? chapterOf(GoRouterState s) => course.chapters
      .where((c) => c.id == s.pathParameters['chapterId'])
      .firstOrNull;

  bool byClass(GoRouterState s) => s.uri.queryParameters['from'] == 'class';

  final forum = Forum(course, account);

  // In the order of the bottom navigation.
  final tabs = [
    GoRoute(
      path: '/',
      builder: (context, state) => HomeScreen(
        course: course,
        progress: progress,
        account: account,
        forum: forum,
      ),
    ),
    GoRoute(
      path: '/classes',
      builder: (context, state) =>
          ClassesScreen(course: course, progress: progress),
    ),
    GoRoute(
      path: '/path',
      builder: (context, state) =>
          PathScreen(course: course, progress: progress, account: account),
    ),
    GoRoute(
      path: '/rewards',
      builder: (context, state) => RewardsScreen(
        course: course,
        progress: progress,
        account: account,
        shop: state.uri.queryParameters['part'] == 'shop',
      ),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => ProfileScreen(
        course: course,
        progress: progress,
        toCalendar: state.extra as int?,
      ),
    ),
  ];

  String? news(String path) => switch (path) {
    '/classes' when unseenClass(course, progress) => 'Ada kelas baru',
    '/rewards' when rewardWaits(course, progress) => 'Ada yang siap dibuka',
    _ => null,
  };

  Widget frame(GoRouterState state, Widget child) {
    if (state.uri.path == '/classes') {
      // Not during a build: the badge listens to the store.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => progress.sawClasses(course.added.map((c) => c.id)),
      );
    }
    return AppShell(
      location: state.uri.path,
      course: course,
      progress: progress,
      news: news,
      child: child,
    );
  }

  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      if (swipeTabs)
        StatefulShellRoute(
          builder: (context, state, shell) => frame(state, shell),
          navigatorContainerBuilder: (context, shell, children) => SwipeTabs(
            index: shell.currentIndex,
            onSwipe: shell.goBranch,
            children: children,
          ),
          branches: [
            for (final tab in tabs)
              StatefulShellBranch(preload: true, routes: [tab]),
          ],
        )
      else
        ShellRoute(
          builder: (context, state, child) => frame(state, child),
          routes: tabs,
        ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) =>
            ProfileEditScreen(course: course, progress: progress),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => SettingsScreen(
          progress: progress,
          account: account,
          appTheme: appTheme,
          canRemind: reminders != null,
          forum: forum,
        ),
      ),
      GoRoute(
        path: '/settings/visibility',
        redirect: (context, state) => account.available ? null : '/settings',
        builder: (context, state) => VisibilitySettingsScreen(forum: forum),
      ),
      GoRoute(
        path: '/settings/account',
        redirect: (context, state) => account.available ? null : '/settings',
        builder: (context, state) => AccountSettingsScreen(account: account),
      ),
      GoRoute(
        path: '/settings/email',
        redirect: (context, state) => account.signedIn && !account.sessionEnded
            ? null
            : '/settings/account',
        builder: (context, state) => ChangeEmailScreen(account: account),
      ),
      GoRoute(
        path: '/settings/password',
        redirect: (context, state) => account.signedIn && !account.sessionEnded
            ? null
            : '/settings/account',
        builder: (context, state) => PasswordScreen(account: account),
      ),
      GoRoute(
        path: '/settings/learning',
        builder: (context, state) =>
            LearningSettingsScreen(progress: progress, reminders: reminders),
      ),
      GoRoute(
        path: '/settings/display',
        builder: (context, state) =>
            DisplaySettingsScreen(progress: progress, appTheme: appTheme),
      ),
      GoRoute(
        path: '/lesson/:chapterId/:lessonId',
        redirect: (context, state) {
          final lesson = lessonOf(state);
          if (lesson != null &&
              lessonLock(course, progress, lesson, byClass: byClass(state)) !=
                  null) {
            return classUrl(
              course.chapterOf(lesson).id,
              from: byClass(state) ? 'class' : 'path',
            );
          }
          return lesson != null && needsLogin(course, lesson.id, account)
              ? Uri(
                  path: '/auth',
                  queryParameters: {
                    'next': lessonUrl(lesson.id, byClass: byClass(state)),
                  },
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
                  place: placeOf(
                    course,
                    progress,
                    course.chapterOf(lesson).id,
                    byClass: byClass(state),
                  ),
                  byClass: byClass(state),
                  progress: progress,
                  account: account,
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
                      course: course,
                      lesson: lesson,
                      chapter: course.chapterOf(lesson),
                      next: lessonAfter(
                        course,
                        progress,
                        lesson,
                        byClass: byClass(state),
                      ),
                      byClass: byClass(state),
                      repeat: state.uri.queryParameters['repeat'] == '1',
                      progress: progress,
                      account: account,
                    );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/class/:chapterId',
        pageBuilder: (context, state) {
          final id = state.pathParameters['chapterId'];
          final tag = state.extra as String?;
          final chapter = chapterOf(state);
          final soon = course.soon.where((c) => c.title == id).firstOrNull;
          return CustomTransitionPage(
            key: state.pageKey,
            transitionDuration: motion(context, 300),
            reverseTransitionDuration: motion(context, 260),
            transitionsBuilder: (_, animation, _, child) => FadeTransition(
              opacity: animation.drive(CurveTween(curve: settle)),
              child: child,
            ),
            child: chapter != null
                ? ClassScreen(
                    course: course,
                    chapter: chapter,
                    progress: progress,
                    account: account,
                    byClass: state.uri.queryParameters['from'] != 'path',
                    tag: tag,
                  )
                : soon != null
                ? ClassScreen.soon(
                    course: course,
                    soon: soon,
                    progress: progress,
                    account: account,
                    tag: tag,
                  )
                : const NotFoundScreen(),
          );
        },
      ),
      GoRoute(
        path: '/class/:chapterId/done',
        redirect: (context, state) {
          final chapter = chapterOf(state);
          return chapter == null || isFinished(chapter, progress)
              ? null
              : classUrl(chapter.id, from: byClass(state) ? 'class' : 'path');
        },
        builder: (context, state) {
          final chapter = chapterOf(state);
          return chapter == null
              ? const NotFoundScreen()
              : ClassDoneScreen(
                  course: course,
                  chapter: chapter,
                  next: lessonAfter(
                    course,
                    progress,
                    chapter.lessons.last,
                    byClass: byClass(state),
                  ),
                  byClass: byClass(state),
                  progress: progress,
                  account: account,
                );
        },
      ),
      GoRoute(
        path: '/exam/:chapterId',
        redirect: (context, state) {
          final chapter = chapterOf(state);
          return chapter == null
              ? null
              : !examOpen(course, progress, chapter)
              ? classUrl(chapter.id, from: 'path')
              : needsLogin(course, chapter.lessons.first.id, account)
              ? Uri(
                  path: '/auth',
                  queryParameters: {'next': '/exam/${chapter.id}'},
                ).toString()
              : null;
        },
        builder: (context, state) {
          final chapter = chapterOf(state);
          return chapter == null
              ? const NotFoundScreen()
              : ExamScreen(
                  course: course,
                  chapter: chapter,
                  progress: progress,
                  account: account,
                );
        },
      ),
      GoRoute(
        path: '/forum',
        builder: (context, state) => ForumScreen(
          progress: progress,
          forum: forum,
          part:
              PostKind.values.asNameMap()[state.uri.queryParameters['part']] ??
              PostKind.chat,
        ),
      ),
      GoRoute(
        path: '/forum/ask',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          final lesson = [for (final c in course.chapters) ...c.lessons]
              .where((l) => l.id == query['lesson'])
              .firstOrNull;
          return lesson == null
              ? const NotFoundScreen()
              : ForumAskScreen(
                  forum: forum,
                  lesson: lesson,
                  step: int.tryParse(query['step'] ?? ''),
                  code: state.extra as String?,
                );
        },
      ),
      GoRoute(
        path: '/forum/person/:name',
        builder: (context, state) => ForumMemberScreen(
          forum: forum,
          name: state.pathParameters['name']!,
        ),
      ),
      GoRoute(
        path: '/forum/post/:id',
        builder: (context, state) => ForumPostScreen(
          id: int.tryParse(state.pathParameters['id']!),
          forum: forum,
          progress: progress,
        ),
      ),
      GoRoute(
        path: '/stickers',
        builder: (context, state) =>
            StickersScreen(course: course, progress: progress),
      ),
      GoRoute(
        path: '/project/:chapterId',
        redirect: (context, state) =>
            '/lesson/${state.pathParameters['chapterId']}/project',
      ),
      GoRoute(
        path: '/reward/:chapterId',
        builder: (context, state) {
          final chapter = chapterOf(state);
          return chapter == null || boxStateOf(chapter, progress) == null
              ? const NotFoundScreen()
              : RewardScreen(
                  chapter: chapter,
                  reward: Reward.of(chapter.id)!,
                  progress: progress,
                );
        },
      ),
      GoRoute(
        path: '/auth',
        redirect: (context, state) =>
            !account.available || (account.signedIn && !account.sessionEnded)
            ? '/profile'
            : null,
        builder: (context, state) => AuthScreen(
          account: account,
          next: state.uri.queryParameters['next'],
        ),
      ),
    ],
  );
}
