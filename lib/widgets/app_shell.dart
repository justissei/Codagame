import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _tabs = [
  (path: '/', label: 'Beranda', icon: Icons.home_outlined),
  (path: '/classes', label: 'Kelas', icon: Icons.menu_book_outlined),
  (path: '/path', label: 'Jalur', icon: Icons.route_outlined),
  (path: '/rewards', label: 'Hadiah', icon: Icons.card_giftcard),
  (path: '/settings', label: 'Pengaturan', icon: Icons.settings_outlined),
];

/// Bottom navigation around the top-level screens. Only the open tab
/// shows its name; the others are icons that a screen reader still names.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexWhere((t) => t.path == location);
    return Scaffold(
      body: child,
      // "Pengaturan" has a fifth of the width; larger, it breaks in two.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: NavigationBar(
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          selectedIndex: index < 0 ? 0 : index,
          onDestinationSelected: (i) => context.go(_tabs[i].path),
          destinations: [
            for (final t in _tabs)
              NavigationDestination(icon: Icon(t.icon), label: t.label),
          ],
        ),
      ),
    );
  }
}
