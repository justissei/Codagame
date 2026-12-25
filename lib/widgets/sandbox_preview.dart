import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../sandbox/sandbox_document.dart';
import '../sandbox/sandbox_session.dart';
import '../theme/palette.dart';
import 'markdown_text.dart';
import 'skeleton.dart';

/// The page the code in [sandbox] makes.
class SandboxPreview extends StatelessWidget {
  const SandboxPreview(this.sandbox, {super.key, this.height = 240});

  final SandboxSession sandbox;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Container(
      height: height,
      // A browser page is white in both themes.
      color: Colors.white,
      child: ListenableBuilder(
        listenable: sandbox,
        builder: (context, _) => Stack(
          children: [
            sandbox.view,
            PageSkeleton(loading: sandbox.loading),
          ],
        ),
      ),
    ),
  );
}

/// What [program] does: its page, its console, or both. The console stays away
/// from a page until something is printed.
class ProgramOutput extends StatelessWidget {
  const ProgramOutput(
    this.sandbox,
    this.program, {
    super.key,
    this.height = 240,
  });

  final SandboxSession sandbox;
  final CodeProgram program;
  final double height;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (program.hasPage) SandboxPreview(sandbox, height: height),
      ListenableBuilder(
        listenable: sandbox,
        builder: (context, _) => program.hasPage && sandbox.console.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: EdgeInsets.only(top: program.hasPage ? 16 : 0),
                child: ConsoleView(sandbox.console),
              ),
      ),
    ],
  );
}

/// What the code printed, errors in their own colour.
class ConsoleView extends StatefulWidget {
  const ConsoleView(this.lines, {super.key});

  final List<ConsoleLine> lines;

  @override
  State<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState extends State<ConsoleView> {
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
        Semantics(
          header: true,
          child: Text('Konsol', style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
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
                radius: const Radius.circular(4),
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.lines.isEmpty)
                        Text(
                          'Belum ada yang dicetak.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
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
