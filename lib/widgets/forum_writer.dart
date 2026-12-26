import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../supabase/backend.dart';
import '../theme/palette.dart';
import 'app_sheet.dart';
import 'confirm_leave.dart';
import 'forum_parts.dart';

/// Something longer to write, in a sheet or on its own page. It closes
/// once sent, and asks before throwing a text away.
class ForumWriter extends StatefulWidget {
  const ForumWriter({
    super.key,
    this.title,
    required this.note,
    required this.field,
    required this.button,
    required this.often,
    this.attached,
    this.onSent,
    required this.onSend,
  });

  /// Null where the page around it has one.
  final String? title;
  final String note;
  final String field;
  final String button;

  /// Said when today's limit is reached.
  final String often;

  /// Goes along with the text; shown under the field.
  final Widget? attached;
  final Future<void> Function(String body) onSend;

  /// Instead of closing.
  final VoidCallback? onSent;

  @override
  State<ForumWriter> createState() => _ForumWriterState();
}

class _ForumWriterState extends State<ForumWriter> {
  final _text = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      await widget.onSend(_text.text.trim());
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      problem = forumProblem(e.error, often: widget.often);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sent = problem == null;
      _error = problem;
    });
    if (_sent) (widget.onSent ?? () => Navigator.pop(context))();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final written = _text.text.trim().isNotEmpty;
    return ConfirmLeave(
      active: written && !_busy && !_sent,
      title: 'Buang tulisan ini?',
      message: () => 'Tulisanmu belum terkirim dan akan hilang.',
      leave: 'Buang',
      onLeave: () => Navigator.pop(context),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (widget.title case final title?) SheetTitle(title),
            Text(widget.note, style: text.bodySmall),
            TextField(
              controller: _text,
              autofocus: true,
              readOnly: _busy,
              minLines: 3,
              maxLines: 8,
              maxLength: maxQuestion,
              textCapitalization: TextCapitalization.sentences,
              style: text.bodyMedium,
              decoration: InputDecoration(
                labelText: widget.field,
                alignLabelWithHint: true,
              ),
            ),
            ?widget.attached,
            if (_error case final error?)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: text.bodyMedium!.copyWith(
                    color: Theme.of(context).extension<Palette>()!.error,
                  ),
                ),
              ),
            FilledButton(
              onPressed: written && !_busy ? _send : null,
              child: Text(_busy ? 'Mengirim...' : widget.button),
            ),
          ],
        ),
      ),
    );
  }
}
