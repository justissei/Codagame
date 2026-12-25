import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../store/progress_store.dart';
import 'confirm_leave.dart';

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
  const AppShell({
    super.key,
    required this.location,
    required this.progress,
    required this.child,
  });

  final String location;
  final ProgressStore progress;
  final Widget child;

  String _whatLeavingDoes() {
    final (:days, :freezes) = progress.streak;
    final streak = switch ((days, freezes)) {
      (0, _) => 'Progresmu tetap tersimpan.',
      (_, 0) =>
        'Kalau hari ini dilewati, streak $days harimu mulai lagi dari nol. '
            'Progres lainnya tetap tersimpan.',
      _ =>
        'Kalau hari ini dilewati, satu pelindung terpakai untuk menjaga '
            'streak $days harimu. Progresmu tetap tersimpan.',
    };
    return 'Target hari ini baru ${progress.doneToday} dari ${progress.goal} '
        'pelajaran. $streak';
  }

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexWhere((t) => t.path == location);
    return ListenableBuilder(
      listenable: progress,
      // Once today's goal is met there is nothing left to finish.
      builder: (context, child) => ConfirmLeave(
        active: !progress.goalMet,
        title: 'Keluar dari Kodelima?',
        message: _whatLeavingDoes,
        stay: 'Lanjut belajar',
        onLeave: SystemNavigator.pop,
        child: child!,
      ),
      child: Scaffold(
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
      ),
    );
  }
}
