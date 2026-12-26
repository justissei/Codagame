import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../supabase/backend.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'app_sheet.dart';
import 'confirm_leave.dart';

/// Lets the learner report what is wrong with one exercise. [answer] is what
/// they last tried, as readable text.
Future<void> showReportSheet(
  BuildContext context, {
  required AccountSync account,
  required String lessonId,
  required String exerciseId,
  String? answer,
}) => showReasonSheet(
  context,
  title: 'Ada yang salah di soal ini?',
  reasons: const {
    ReportReason.answer: 'Jawabanku harusnya benar',
    ReportReason.unclear: 'Soalnya membingungkan',
    ReportReason.typo: 'Ada salah ketik',
    ReportReason.other: 'Lainnya',
  },
  withNote: true,
  hint: answer == null ? null : 'Jawaban terakhirmu ikut dikirim.',
  done: 'Balik ke soal',
  send: (reason, message) => account.sendReport((
    lessonId: lessonId,
    exerciseId: exerciseId,
    reason: reason,
    message: message,
    answer: answer,
  )),
);

/// Asks for one of the [reasons], and a note when [withNote].
Future<void> showReasonSheet<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> reasons,
  bool withNote = false,
  String? hint,
  required String done,
  required Future<void> Function(T reason, String note) send,
}) {
  // A field that keeps the focus would reopen the keyboard after the sheet.
  FocusManager.instance.primaryFocus?.unfocus();
  return showAppSheet(
    context,
    // Dragging it away would skip the question about an unsent note.
    enableDrag: false,
    builder: (_) => _ReportSheet<T>(
      title: title,
      reasons: reasons,
      withNote: withNote,
      hint: hint,
      done: done,
      send: send,
    ),
  );
}

class _ReportSheet<T> extends StatefulWidget {
  const _ReportSheet({
    required this.title,
    required this.reasons,
    required this.withNote,
    required this.hint,
    required this.done,
    required this.send,
  });

  final String title;
  final Map<T, String> reasons;
  final bool withNote;

  /// Says what else is sent.
  final String? hint;

  /// The button after sending.
  final String done;
  final Future<void> Function(T reason, String note) send;

  @override
  State<_ReportSheet<T>> createState() => _ReportSheetState<T>();
}

class _ReportSheetState<T> extends State<_ReportSheet<T>> {
  final _message = TextEditingController();
  T? _reason;
  String? _error;
  bool _busy = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _message.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null) {
      setState(() => _error = 'Pilih dulu salah satu di atas.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      await widget.send(reason, _message.text.trim());
    } on BackendException catch (e) {
      debugPrint('Report: $e');
      problem = switch (e.error) {
        BackendError.offline ||
        BackendError.slow => 'Belum terkirim. Cek internetmu, lalu coba lagi.',
        BackendError.tooMany =>
          'Laporan hari ini sudah penuh. Coba lagi besok, ya.',
        _ => 'Belum terkirim. Coba lagi sebentar lagi.',
      };
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = problem;
      _sent = problem == null;
    });
  }

  @override
  Widget build(BuildContext context) => ConfirmLeave(
    active: !_sent && !_busy && _message.text.trim().isNotEmpty,
    title: 'Buang laporan ini?',
    message: () => 'Laporanmu belum terkirim, dan catatannya akan hilang.',
    leave: 'Buang',
    onLeave: () => Navigator.pop(context),
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetTitle(
                _sent ? 'Makasih, laporanmu sudah terkirim.' : widget.title,
                liveRegion: _sent,
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _sent
                      ? [
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(widget.done),
                          ),
                        ]
                      : _form(),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _form() {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 4),
      RadioGroup<T>(
        groupValue: _reason,
        onChanged: (reason) => setState(() {
          _reason = reason;
          _error = null;
        }),
        // The focus colour needs a Material of its own inside the sheet.
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (final MapEntry(key: reason, value: name)
                  in widget.reasons.entries)
                Pressable(
                  child: RadioListTile<T>(
                    value: reason,
                    contentPadding: EdgeInsets.zero,
                    horizontalTitleGap: 8,
                    title: Text(name, style: text.bodyMedium),
                  ),
                ),
            ],
          ),
        ),
      ),
      if (widget.withNote) ...[
        const SizedBox(height: 12),
        TextField(
          controller: _message,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Catatan',
            helperText: 'Boleh kosong',
          ),
        ),
      ],
      if (widget.hint case final hint?) ...[
        const SizedBox(height: 8),
        Text(hint, style: text.bodySmall),
      ],
      if (_error case final error?) ...[
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(error, style: text.bodyMedium!.copyWith(color: p.error)),
        ),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : _send,
        child: Text(_busy ? 'Mengirim...' : 'Kirim laporan'),
      ),
    ];
  }
}
