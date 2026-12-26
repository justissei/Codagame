import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/forum.dart';
import '../widgets/forum_gate.dart';
import '../widgets/forum_writer.dart';
import '../widgets/row_group.dart';

/// Asks about the step of a lesson that is open underneath. The lesson goes
/// along with the question, and the code too unless the learner says no.
class ForumAskScreen extends StatefulWidget {
  const ForumAskScreen({
    super.key,
    required this.forum,
    required this.lesson,
    this.step,
    this.code,
  });

  final Forum forum;
  final Lesson lesson;

  /// Counted from 1.
  final int? step;

  /// What stands in the editor of that step.
  final String? code;

  @override
  State<ForumAskScreen> createState() => _ForumAskScreenState();
}

class _ForumAskScreenState extends State<ForumAskScreen> {
  bool _withCode = true;
  bool _sent = false;

  @override
  Widget build(BuildContext context) => ForumGate(
    forum: widget.forum,
    builder: (context) => ForumPage(
      title: 'Tanya',
      child: _sent
          ? _thanks(context)
          : widget.forum.me!.canWrite
          ? _form(context)
          : const NoWriting(),
    ),
  );

  Widget _form(BuildContext context) {
    final lesson = widget.lesson;
    return ForumWriter(
      note:
          'Tulis bagian mana yang bikin bingung. Pertanyaanmu bisa dilihat '
          'semua orang di forum.',
      field: 'Pertanyaanmu',
      button: 'Kirim pertanyaan',
      often: 'Sehari maksimal 5 pertanyaan. Lanjut besok, ya.',
      attached: RowGroup(
        children: [
          GroupRow(
            leading: Icon(lesson.icon),
            title: lesson.title,
            note: widget.step == null
                ? 'Ikut dikirim'
                : 'Ikut dikirim, langkah ${widget.step}',
          ),
          if (widget.code != null)
            GroupBox(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                value: _withCode,
                onChanged: (on) => setState(() => _withCode = on),
                title: Text(
                  'Kirim kodeku juga',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
        ],
      ),
      photos: true,
      onSend: (body, photo) => widget.forum.ask(
        body,
        widget.forum.course.chapterOf(lesson),
        lesson: lesson,
        step: widget.step,
        code: _withCode ? widget.code : null,
        photo: photo,
      ),
      onSent: () => setState(() => _sent = true),
    );
  }

  Widget _thanks(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            'Pertanyaanmu sudah terkirim. Kalau ada yang membalas, kabarnya '
            'muncul di Beranda.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        FilledButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
          child: const Text('Balik ke pelajaran'),
        ),
      ],
    ),
  );
}
