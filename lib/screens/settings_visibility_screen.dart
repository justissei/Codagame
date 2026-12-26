import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../supabase/backend.dart';
import '../theme/palette.dart';
import '../widgets/forum_gate.dart';
import '../widgets/forum_parts.dart';
import '../widgets/row_group.dart';
import '../widgets/settings_page.dart';

/// Visibilitas: what others in the forum see of the learner, and who they
/// blocked there.
class VisibilitySettingsScreen extends StatelessWidget {
  const VisibilitySettingsScreen({super.key, required this.forum});

  final Forum forum;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([forum, forum.account]),
    builder: (context, _) => SettingsPage(
      title: 'Visibilitas',
      children: forum.me != null
          ? [_Private(forum), _Blocked(forum)]
          : forum.account.user == null
          ? _step(
              context,
              'Masuk ke akunmu dulu untuk mengatur siapa yang bisa melihat '
                  'profilmu.',
              'Masuk ke akun',
              '/auth',
            )
          : forum.known
          ? _step(
              context,
              'Profilmu belum bisa dilihat siapa pun, karena kamu belum ikut '
                  'forum.',
              'Buka forum',
              '/forum',
            )
          : [
              if (forum.error case final error?)
                ForumTrouble(error, onRetry: forum.refreshMe)
              else
                Text(
                  'Memuat...',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
            ],
    ),
  );

  List<Widget> _step(
    BuildContext context,
    String why,
    String button,
    String url,
  ) => [
    Text(why, style: Theme.of(context).textTheme.bodyMedium),
    FilledButton(onPressed: () => context.push(url), child: Text(button)),
  ];
}

class _Private extends StatefulWidget {
  const _Private(this.forum);

  final Forum forum;

  @override
  State<_Private> createState() => _PrivateState();
}

class _PrivateState extends State<_Private> {
  /// What was asked for, while the server has not answered.
  bool? _asked;
  BackendError? _error;

  Future<void> _set(bool on) async {
    setState(() {
      _asked = on;
      _error = null;
    });
    BackendError? error;
    try {
      await widget.forum.setPrivate(on: on);
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      error = e.error;
    }
    if (!mounted) return;
    setState(() {
      _asked = null;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) => RowGroup(
    footer: Text(
      'Kalau nyala, orang lain di forum cuma bisa melihat nama forum dan foto '
      'profilmu. Tulisanmu di forum tetap terlihat.',
    ),
    children: [
      GroupBox(
        padding: EdgeInsets.zero,
        child: SwitchListTile(
          value: _asked ?? widget.forum.me!.isPrivate,
          onChanged: _asked == null ? _set : null,
          title: Text(
            'Akun privat',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
      if (_error case final error?) GroupBox(child: _Problem(error)),
    ],
  );
}

class _Problem extends StatelessWidget {
  const _Problem(this.error);

  final BackendError error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      forumProblem(error),
      style: Theme.of(context).textTheme.bodyMedium!
          .copyWith(color: Theme.of(context).extension<Palette>()!.error),
    ),
  );
}

class _Blocked extends StatefulWidget {
  const _Blocked(this.forum);

  final Forum forum;

  @override
  State<_Blocked> createState() => _BlockedState();
}

class _BlockedState extends State<_Blocked> {
  List<String>? _names;
  BackendError? _error;

  @override
  void initState() {
    super.initState();
    _run(() async {});
  }

  /// Does [change], then asks for the list again.
  Future<void> _run(Future<void> Function() change) async {
    try {
      await change();
      final names = await widget.forum.blocked();
      if (mounted) {
        setState(() {
          _names = names;
          _error = null;
        });
      }
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      if (mounted) setState(() => _error = e.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final names = _names;
    return RowGroup(
      title: 'Pengguna yang diblokir',
      children: [
        for (final name in names ?? const <String>[])
          GroupBox(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: Row(
              children: [
                Expanded(child: Text(name, style: text.bodyMedium)),
                TextButton(
                  onPressed: () =>
                      _run(() => widget.forum.block(name, blocked: false)),
                  child: Text(
                    'Buka blokir',
                    semanticsLabel: 'Buka blokir $name',
                  ),
                ),
              ],
            ),
          ),
        if (_error case final error?)
          GroupBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Problem(error),
                if (names == null)
                  TextButton(
                    onPressed: () => _run(() async {}),
                    child: const Text('Coba lagi'),
                  ),
              ],
            ),
          )
        else if (names == null || names.isEmpty)
          GroupBox(
            child: Text(
              names == null ? 'Memuat...' : 'Belum ada.',
              style: text.bodyMedium,
            ),
          ),
      ],
    );
  }
}
