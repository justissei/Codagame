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
      // "Pengaturan" just fits a fifth of 360, even in bold; scaled up, it breaks.
      // The padding keeps it off the edge of the screen.
      bottomNavigationBar: ColoredBox(
        color: NavigationBarTheme.of(context).backgroundColor!,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: MediaQuery.withNoTextScaling(
            child: NavigationBar(
              labelBehavior: MediaQuery.sizeOf(context).width < 360
                  ? NavigationDestinationLabelBehavior.alwaysHide
                  : NavigationDestinationLabelBehavior.onlyShowSelected,
              selectedIndex: index < 0 ? 0 : index,
              onDestinationSelected: (i) => context.go(_tabs[i].path),
              destinations: [
                for (final t in _tabs)
                  NavigationDestination(icon: Icon(t.icon), label: t.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
