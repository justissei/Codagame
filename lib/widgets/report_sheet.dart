import 'package:material_ui/material_ui.dart';

import '../logic/sync.dart';
import '../supabase/backend.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'confirm_leave.dart';

/// Lets the learner report what is wrong with one exercise. [answer] is what
/// they last tried, as readable text.
Future<void> showReportSheet(
  BuildContext context, {
  required AccountSync account,
  required String lessonId,
  required String exerciseId,
  String? answer,
}) {
  // A field that keeps the focus would reopen the keyboard after the sheet.
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // Dragging it away would skip the question about an unsent note.
    enableDrag: false,
    useSafeArea: true,
    backgroundColor: Theme.of(context).extension<Palette>()!.surface,
    elevation: 0,
    sheetAnimationStyle: AnimationStyle(
      duration: motion(context),
      reverseDuration: motion(context, 200),
      curve: settle,
    ),
    constraints: const BoxConstraints(maxWidth: 720),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ReportSheet(
      answer: answer,
      send: (reason, message) => account.sendReport((
        lessonId: lessonId,
        exerciseId: exerciseId,
        reason: reason,
        message: message,
        answer: answer,
      )),
    ),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.answer, required this.send});

  final String? answer;
  final Future<void> Function(ReportReason reason, String message) send;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _message = TextEditingController();
  ReportReason? _reason;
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
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: _sent,
                      child: Text(
                        _sent
                            ? 'Makasih, laporanmu sudah terkirim.'
                            : 'Ada yang salah di soal ini?',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ],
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
                            child: const Text('Balik ke soal'),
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
      RadioGroup<ReportReason>(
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
              for (final reason in ReportReason.values)
                Pressable(
                  child: RadioListTile<ReportReason>(
                    value: reason,
                    contentPadding: EdgeInsets.zero,
                    horizontalTitleGap: 8,
                    title: Text(switch (reason) {
                      ReportReason.answer => 'Jawabanku harusnya benar',
                      ReportReason.unclear => 'Soalnya membingungkan',
                      ReportReason.typo => 'Ada salah ketik',
                      ReportReason.other => 'Lainnya',
                    }, style: text.bodyMedium),
                  ),
                ),
            ],
          ),
        ),
      ),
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
      if (widget.answer != null) ...[
        const SizedBox(height: 8),
        Text('Jawaban terakhirmu ikut dikirim.', style: text.bodySmall),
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
