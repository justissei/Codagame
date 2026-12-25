import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/rewards.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../theme/editor_theme.dart';
import '../theme/palette.dart';
import '../widgets/code_editor.dart';
import '../widgets/markdown_text.dart';
import '../widgets/sandbox_preview.dart';

/// Write code and see what it makes: two tabs on a phone, side by side when
/// there is room. The lesson player owns the code and the checking.
class CodeEditExercise extends StatefulWidget {
  const CodeEditExercise({
    super.key,
    required this.step,
    required this.controller,
    required this.focusNode,
    required this.sandbox,
    required this.checking,
    required this.report,
    required this.locked,
    this.theme,
    this.showGoals = false,
  });

  final CodeEditStep step;
  final TextEditingController controller;
  final FocusNode focusNode;
  final SandboxSession sandbox;
  final bool checking;
  final SandboxReport? report;
  final bool locked;

  /// The reward whose colours the editor wears; null for the standard ones.
  final Reward? theme;

  /// Lists what the code must have under the editor, before any check.
  final bool showGoals;

  @override
  State<CodeEditExercise> createState() => _CodeEditExerciseState();
}

class _CodeEditExerciseState extends State<CodeEditExercise>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this)
    ..addListener(_tabChanged);

  void _tabChanged() {
    if (_tabs.index == 1) widget.focusNode.unfocus();
    setState(() {});
  }

  @override
  void didUpdateWidget(CodeEditExercise old) {
    super.didUpdateWidget(old);
    if (widget.checking && !old.checking) _tabs.index = 1;
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Kembalikan kode awal?'),
        content: const Text('Kode yang sudah kamu tulis akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ulang dari awal'),
          ),
        ],
      ),
    );
    if (mounted && (sure ?? false)) {
      widget.controller.text = widget.step.starter;
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Theme(
          data: editorTheme(Theme.of(context), widget.theme),
          child: CodeEditor(
            controller: widget.controller,
            focusNode: widget.focusNode,
            readOnly: widget.locked,
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) => TextButton(
              // No side padding, so the label lines up with the editor.
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed:
                  widget.locked || widget.controller.text == widget.step.starter
                  ? null
                  : _reset,
              child: const Text('Ulang dari awal'),
            ),
          ),
        ),
        if (widget.showGoals) ...[
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              'Yang harus ada',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final check in widget.step.checks) _CheckRow(check),
        ],
      ],
    );
    final result = _Result(
      step: widget.step,
      controller: widget.controller,
      sandbox: widget.sandbox,
      checking: widget.checking,
      report: widget.report,
    );

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 640) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: code),
              const SizedBox(width: 16),
              Expanded(child: result),
            ],
          );
        }
        final showResult = _tabs.index == 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // On the web, hiding the page would end a running check.
            IgnorePointer(
              ignoring: widget.checking,
              child: ExcludeFocus(
                excluding: widget.checking,
                child: TabBar(
                  controller: _tabs,
                  tabs: const [
                    Tab(height: 48, text: 'Kode'),
                    Tab(height: 48, text: 'Hasil'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Kept alive, so undo and the scroll position survive a look at
            // the result.
            Visibility(visible: !showResult, maintainState: true, child: code),
            if (showResult) result,
          ],
        );
      },
    );
  }
}

/// The page the code makes, the check list and the console. Runs the code
/// when it appears and after a pause in typing, never while it is hidden.
class _Result extends StatefulWidget {
  const _Result({
    required this.step,
    required this.controller,
    required this.sandbox,
    required this.checking,
    required this.report,
  });

  final CodeEditStep step;
  final TextEditingController controller;
  final SandboxSession sandbox;
  final bool checking;
  final SandboxReport? report;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> {
  late String _code = widget.controller.text;
  Timer? _pause;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_typed);
    // A check, running or done, already shows this code.
    if (!widget.checking && widget.report == null) _run();
  }

  @override
  void didUpdateWidget(_Result old) {
    super.didUpdateWidget(old);
    // A late preview would replace the check.
    if (widget.checking) _pause?.cancel();
  }

  @override
  void dispose() {
    _pause?.cancel();
    widget.controller.removeListener(_typed);
    super.dispose();
  }

  void _typed() {
    // Moving the cursor notifies too.
    if (widget.controller.text == _code) return;
    _code = widget.controller.text;
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 500), _run);
  }

  void _run() => widget.sandbox.run(
    SandboxJob(widget.step.programFor([_code]), limitMs: 200),
  );

  @override
  Widget build(BuildContext context) {
    final passed = widget.report?.passed ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SandboxPreview(widget.sandbox),
        if (passed.length == widget.step.checks.length)
          for (final (i, check) in widget.step.checks.indexed)
            _CheckRow(check, passed: passed[i]),
        ListenableBuilder(
          listenable: widget.sandbox,
          builder: (context, _) => widget.sandbox.console.isEmpty
              ? const SizedBox.shrink()
              : _Console(widget.sandbox.console),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow(this.check, {this.passed});

  final Check check;

  /// Null while it has not been checked.
  final bool? passed;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          switch (passed) {
            null => Icon(
              Icons.radio_button_unchecked,
              size: 20,
              color: p.inkMuted,
            ),
            true => Icon(
              Icons.check,
              size: 20,
              color: p.success,
              semanticLabel: 'Sudah',
            ),
            false => Icon(
              Icons.close,
              size: 20,
              color: p.error,
              semanticLabel: 'Belum',
            ),
          },
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              passed ?? true ? check.label : check.message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _Console extends StatefulWidget {
  const _Console(this.lines);

  final List<ConsoleLine> lines;

  @override
  State<_Console> createState() => _ConsoleState();
}

class _ConsoleState extends State<_Console> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final style = codeStyle(p).copyWith(height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text('Konsol', style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: ColoredBox(
            color: p.tileEmpty,
            // Capped, so 200 lines do not push the feedback far down.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: RawScrollbar(
                controller: _scroll,
                thumbVisibility: true,
                thumbColor: p.inkMuted,
                thickness: 4,
                radius: const Radius.circular(2),
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final line in widget.lines)
                        if (line.isError)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 20,
                                color: p.error,
                                semanticLabel: 'Error',
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  line.text,
                                  style: style.copyWith(color: p.error),
                                ),
                              ),
                            ],
                          )
                        else
                          Text(line.text, style: style),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
