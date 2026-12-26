import 'dart:math';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'catch_badge.dart';
import 'confirm_leave.dart';
import 'sticker_tile.dart';

const _tabs = [
  (path: '/', label: 'Beranda', icon: Icons.home_outlined, open: Icons.home),
  (
    path: '/classes',
    label: 'Kelas',
    icon: Icons.menu_book_outlined,
    open: Icons.menu_book,
  ),
  (
    path: '/path',
    label: 'Jalur',
    icon: Icons.route_outlined,
    open: Icons.route,
  ),
  (
    path: '/rewards',
    label: 'Koleksi',
    icon: Icons.auto_awesome_mosaic_outlined,
    open: Icons.auto_awesome_mosaic,
  ),
  (
    // The learner's photo once there is one.
    path: '/settings',
    label: 'Pengaturan',
    icon: Icons.person_outline,
    open: Icons.person,
  ),
];

/// Bottom navigation around the top-level screens. Only the open tab
/// shows its name; the others are icons that a screen reader still names.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.location,
    required this.course,
    required this.progress,
    this.news,
    required this.child,
  });

  final String location;
  final Course course;
  final ProgressStore progress;

  /// What the badge on the tab at this path says; null for no badge.
  final String? Function(String path)? news;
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

  Widget _icon(String path, IconData icon) => path == '/settings'
      ? ListenableBuilder(
          listenable: progress,
          builder: (_, _) {
            final photo = photoOf(course, progress);
            final frame = frameOf(progress);
            return photo == null && frame == null
                ? Icon(icon)
                : ProfilePhoto(photo, frame: frame, size: 28);
          },
        )
      : _TabIcon(progress, () => news?.call(path), icon);

  @override
  Widget build(BuildContext context) {
    final index = _tabs.indexWhere((t) => t.path == location);
    final named = MediaQuery.sizeOf(context).width >= 360;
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
        // Rounded on top only: "Pengaturan" needs the full width. It just fits
        // its fifth of a 360 phone, even in bold; scaled up, it breaks.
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
                  child: SafeArea(
                    top: false,
                    child: _Pill(max(index, 0), named: named),
                  ),
                ),
                MediaQuery.withNoTextScaling(
                  child: NavigationBar(
                    backgroundColor: Colors.transparent,
                    labelBehavior: named
                        ? NavigationDestinationLabelBehavior.onlyShowSelected
                        : NavigationDestinationLabelBehavior.alwaysHide,
                    selectedIndex: index < 0 ? 0 : index,
                    onDestinationSelected: (i) => context.go(_tabs[i].path),
                    destinations: [
                      for (final t in _tabs)
                        Pressable(
                          scale: Pressable.small,
                          child: NavigationDestination(
                            icon: _icon(t.path, t.icon),
                            selectedIcon: _icon(t.path, t.open),
                            label: t.label,
                          ),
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

/// Sits behind the icon of the open tab and slides to the next one.
class _Pill extends StatelessWidget {
  const _Pill(this.index, {required this.named});

  final int index;

  /// Whether the open tab shows its name, which lifts the icon.
  final bool named;

  @override
  Widget build(BuildContext context) => AnimatedAlign(
    alignment: Alignment(index * 2 / (_tabs.length - 1) - 1, 0),
    duration: motion(context, 280),
    curve: settle,
    child: FractionallySizedBox(
      widthFactor: 1 / _tabs.length,
      child: Align(
        heightFactor: 1,
        child: Container(
          width: 64,
          height: 32,
          margin: EdgeInsets.only(bottom: named ? 20 : 0),
          decoration: BoxDecoration(
            color: Theme.of(context).extension<Palette>()!.tileEmpty,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
  );
}

class _TabIcon extends StatelessWidget {
  const _TabIcon(this.progress, this.news, this.icon);

  final ProgressStore progress;
  final String? Function() news;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final said = news();
      return Badge(
        isLabelVisible: said != null,
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        // The dot itself is 10; the default would stretch it over the icon.
        largeSize: 10,
        label: const CatchBadge(),
        child: Icon(icon, semanticLabel: said),
      );
    },
  );
}
