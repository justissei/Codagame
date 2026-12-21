import 'package:go_router/go_router.dart';

import 'screens/not_found_screen.dart';
import 'screens/placeholder_screen.dart';

GoRouter createRouter({String initialLocation = '/'}) {
  GoRoute page(String path, String Function(GoRouterState) title) => GoRoute(
    path: path,
    builder: (context, state) => PlaceholderScreen(title: title(state)),
  );

  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      page('/', (_) => 'Beranda'),
      page('/path', (_) => 'Peta jalur'),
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
      page('/settings', (_) => 'Pengaturan'),
    ],
  );
}
