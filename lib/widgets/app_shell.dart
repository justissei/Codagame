import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _tabs = [
  (path: '/', label: 'Beranda', icon: Icons.home_outlined),
  (path: '/path', label: 'Jalur', icon: Icons.route_outlined),
  (path: '/settings', label: 'Pengaturan', icon: Icons.settings_outlined),
];

/// Bottom navigation around the three top-level screens.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexWhere((t) => t.path == location);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }
}
