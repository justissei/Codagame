import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../supabase/backend.dart';
import '../supabase/forum_backend.dart';
import '../theme/palette.dart';
import 'app_sheet.dart';
import 'confirm.dart';
import 'forum_gate.dart';
import 'forum_parts.dart';
import 'report_sheet.dart';
import 'tap_row.dart';

const _reasons = {
  ForumReason.rude: 'Kasar atau menghina',
  ForumReason.unsafe: 'Isi seksual, kekerasan, atau ilegal',
  ForumReason.spam: 'Promosi atau spam',
  ForumReason.private: 'Membagikan data pribadi',
  ForumReason.other: 'Lainnya',
};

/// What one can do with a text: delete one's own, report or block for others.
/// True when it is gone for the reader afterwards.
Future<bool> showPostActions(
  BuildContext context,
  Forum forum,
  ForumPost post,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final name = post.author;
  final pick = await _choose(context, name, {
    if (post.mine)
      'delete': 'Hapus tulisan ini'
    else ...{
      'profile': 'Lihat profil $name',
      'report': 'Laporkan tulisan ini',
      ..._aboutPerson(name),
    },
  });
  if (!context.mounted) return false;
  switch (pick) {
    case 'profile':
      openMember(context, name);
      return false;
    case 'report':
      await _report(
        context,
        'Kenapa tulisan ini dilaporkan?',
        (reason) => forum.report(reason, post),
      );
      return false;
    case 'delete':
      return _confirmed(
        context,
        title: 'Hapus tulisan ini?',
        message: post.replies > 0
            ? 'Balasannya (${post.replies}) ikut terhapus. Ini nggak bisa '
                  'dibatalkan.'
            : 'Ini nggak bisa dibatalkan.',
        yes: 'Hapus',
        run: () => forum.delete(post),
      );
  }
  if (!context.mounted) return false;
  return _toPerson(context, forum, name, pick);
}

/// Reports or blocks someone from their profile. True when they are blocked.
Future<bool> showMemberActions(
  BuildContext context,
  Forum forum,
  String name,
) async {
  final pick = await _choose(context, name, _aboutPerson(name));
  if (!context.mounted) return false;
  return _toPerson(context, forum, name, pick);
}

void openMember(BuildContext context, String name) =>
    context.push('/forum/person/$name');

Map<String, String> _aboutPerson(String name) => {
  'person': 'Laporkan $name',
  'block': 'Blokir $name',
};

Future<void> _report(
  BuildContext context,
  String title,
  Future<void> Function(ForumReason) send,
) => showReasonSheet(
  context,
  title: title,
  reasons: _reasons,
  done: 'Balik ke forum',
  send: (reason, _) => send(reason),
);

Future<bool> _toPerson(
  BuildContext context,
  Forum forum,
  String name,
  String? pick,
) async {
  switch (pick) {
    case 'person':
      await _report(
        context,
        'Kenapa $name dilaporkan?',
        (reason) => forum.reportMember(reason, name),
      );
    case 'block':
      return _confirmed(
        context,
        title: 'Blokir $name?',
        message:
            'Kamu nggak akan melihat tulisannya lagi, dan dia nggak bisa '
            'membalas pertanyaan atau project-mu. Blokirnya bisa dibuka lagi '
            'di Aturan forum.',
        yes: 'Blokir',
        run: () => forum.block(name, blocked: true),
      );
  }
  return false;
}

Future<String?> _choose(
  BuildContext context,
  String title,
  Map<String, String> options,
) async {
  String? picked;
  await showAppSheet(
    context,
    builder: (sheet) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(4, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: SheetTitle(title),
            ),
            for (final MapEntry(:key, value: name) in options.entries)
              SheetRow(name, () {
                picked = key;
                Navigator.pop(sheet);
              }),
          ],
        ),
      ),
    ),
  );
  return picked;
}

/// Runs what was confirmed, and says so when it did not work.
Future<bool> _confirmed(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  required Future<void> Function() run,
}) async {
  if (!await confirm(context, title: title, message: message, yes: yes)) {
    return false;
  }
  try {
    await run();
    return true;
  } on BackendException catch (e) {
    debugPrint('Forum: $e');
    if (context.mounted) {
      await showAppSheet(
        context,
        builder: (_) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
            child: SheetTitle(forumProblem(e.error), liveRegion: true),
          ),
        ),
      );
    }
    return false;
  }
}

/// One choice in a sheet.
class SheetRow extends StatelessWidget {
  const SheetRow(this.name, this.onTap, {super.key});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TapRow(
    label: name,
    onTap: onTap,
    child: Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: Text(name, style: Theme.of(context).textTheme.bodyMedium),
    ),
  );
}

/// The rules again, the learner's own name, and the people they blocked.
Future<void> showForumRules(BuildContext context, Forum forum) => showAppSheet(
  context,
  builder: (_) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const SheetTitle('Aturan forum'),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                const ForumRules(),
                Text(
                  'Namamu di sini: ${forum.me!.name}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                _Blocked(forum),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Semantics(
          header: true,
          child: Text('Yang kamu blokir', style: text.titleMedium),
        ),
        if (_error case final error?)
          Text(
            forumProblem(error),
            style: text.bodyMedium!.copyWith(
              color: Theme.of(context).extension<Palette>()!.error,
            ),
          )
        else if (names == null)
          Text('Memuat...', style: text.bodyMedium)
        else if (names.isEmpty)
          Text('Belum ada.', style: text.bodyMedium),
        for (final name in names ?? const <String>[])
          Row(
            children: [
              Expanded(child: Text(name, style: text.bodyMedium)),
              TextButton(
                onPressed: () =>
                    _run(() => widget.forum.block(name, blocked: false)),
                child: Text('Buka blokir', semanticsLabel: 'Buka blokir $name'),
              ),
            ],
          ),
      ],
    );
  }
}
