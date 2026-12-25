import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// A page opened from a tab, such as one category of Pengaturan: a way back,
/// its name and its content.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.title,
    required this.children,
    this.fallback = '/settings',
  });

  final String title;
  final List<Widget> children;

  /// Where the way back leads when nothing is under this page.
  final String fallback;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Kembali',
                      onPressed: () async {
                        // Unlike context.pop, this lets a page ask first.
                        final handled = await Navigator.maybePop(context);
                        if (!handled && context.mounted) context.go(fallback);
                      },
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                // Not a ListView: that drops a half-typed name once it
                // scrolls away.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: Rise.all(children),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
