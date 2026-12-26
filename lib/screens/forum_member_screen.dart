import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import '../widgets/class_card.dart';
import '../widgets/forum_actions.dart';
import '../widgets/forum_gate.dart';
import '../widgets/profile_parts.dart';
import 'home_logic.dart';

/// Someone from the forum: the public half of Profil. One's own shows what the
/// others see.
class ForumMemberScreen extends StatelessWidget {
  const ForumMemberScreen({super.key, required this.forum, required this.name});

  final Forum forum;
  final String name;

  @override
  Widget build(BuildContext context) => ForumGate(
    forum: forum,
    builder: (_) => _Member(forum: forum, name: name),
  );
}

class _Member extends StatefulWidget {
  const _Member({required this.forum, required this.name});

  final Forum forum;
  final String name;

  @override
  State<_Member> createState() => _MemberState();
}

class _MemberState extends State<_Member> {
  ForumMember? _who;
  bool _loading = true;
  BackendError? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    ForumMember? who;
    BackendError? error;
    try {
      who = await widget.forum.person(widget.name);
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      error = e.error;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _who = who;
      _error = error;
    });
  }

  Future<void> _more() async {
    final blocked = await showMemberActions(context, widget.forum, widget.name);
    if (blocked && mounted) context.go('/forum');
  }

  @override
  Widget build(BuildContext context) {
    final who = _who;
    return ForumPage(
      title: 'Profil',
      back: '/forum',
      action: who == null || who.mine
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              tooltip: 'Pilihan',
              onPressed: _more,
            ),
      child: _loading
          ? const ForumLoading()
          : _error != null
          ? ForumTrouble(_error!, onRetry: _load)
          : who == null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Profil ini nggak ada, atau orangnya kamu blokir.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          : _profile(context, who),
    );
  }

  Widget _profile(BuildContext context, ForumMember who) {
    final course = widget.forum.course;
    final started = [
      for (final c in course.chapters)
        if (progressOf(c, who.done) > 0) c,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          ProfileHead(course, who),
          if (who.isPrivate)
            Text(
              who.mine
                  ? 'Akunmu privat. Orang lain cuma melihat nama dan fotomu.'
                  : 'Akun ini privat.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            Achievements(course, who),
          if (started.isNotEmpty)
            CardGrid(
              cards: [
                for (final c in started)
                  ClassCard(
                    icon: c.icon,
                    title: c.title,
                    status: classStatus(c, who.done),
                    progress: progressOf(c, who.done),
                    onTap: () => context.push(classUrl(c.id, from: 'class')),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
