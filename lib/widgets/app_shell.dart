import 'dart:math';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'catch_badge.dart';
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
    this.rewardWaits,
    required this.child,
  });

  final String location;
  final ProgressStore progress;

  /// Whether Hadiah gets a badge.
  final bool Function()? rewardWaits;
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
        // Rounded on top only: "Pengaturan" needs the full width.
        // "Pengaturan" just fits a fifth of 360, even in bold; scaled up, it breaks.
        // The padding keeps it off the edge of the screen.
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).extension<Palette>()!.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Stack(
              children: [
                Positioned.fill(
                  child: SafeArea(top: false, child: _Pill(max(index, 0))),
                ),
                MediaQuery.withNoTextScaling(
                  child: NavigationBar(
                    backgroundColor: Colors.transparent,
                    labelBehavior: MediaQuery.sizeOf(context).width < 360
                        ? NavigationDestinationLabelBehavior.alwaysHide
                        : NavigationDestinationLabelBehavior.onlyShowSelected,
                    selectedIndex: index < 0 ? 0 : index,
                    onDestinationSelected: (i) => context.go(_tabs[i].path),
                    destinations: [
                      for (final t in _tabs)
                        NavigationDestination(
                          icon: t.path == '/rewards'
                              ? _RewardIcon(progress, rewardWaits, t.icon)
                              : Icon(t.icon),
                          label: t.label,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sits behind the open tab and slides to the next one.
class _Pill extends StatelessWidget {
  const _Pill(this.index);

  final int index;

  @override
  Widget build(BuildContext context) => AnimatedAlign(
    alignment: Alignment(index * 2 / (_tabs.length - 1) - 1, 0),
    duration: motion(context, 280),
    curve: settle,
    child: FractionallySizedBox(
      widthFactor: 1 / _tabs.length,
      child: Container(
        height: 60,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: Theme.of(context).extension<Palette>()!.tileEmpty,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
  );
}

class _RewardIcon extends StatelessWidget {
  const _RewardIcon(this.progress, this.waits, this.icon);

  final ProgressStore progress;
  final bool Function()? waits;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final badge = waits?.call() ?? false;
      return Badge(
        isLabelVisible: badge,
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        label: const CatchBadge(),
        child: Icon(icon, semanticLabel: badge ? 'Ada yang siap dibuka' : null),
      );
    },
  );
}
