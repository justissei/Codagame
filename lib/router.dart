import 'package:go_router/go_router.dart';

import 'screens/home_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/placeholder_screen.dart';
import 'widgets/app_shell.dart';

GoRouter createRouter({String initialLocation = '/'}) {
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
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          page('/path', (_) => 'Peta jalur'),
          page('/settings', (_) => 'Pengaturan'),
        ],
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (context, state) =>
            PlaceholderScreen(title: 'Pelajaran ${state.pathParameters['id']}'),
        routes: [page('done', (_) => 'Selesai!')],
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
