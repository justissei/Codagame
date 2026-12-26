import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../store/progress_store.dart';
import '../theme/palette.dart';
import '../widgets/class_card.dart';
import 'home_logic.dart';

/// Kelas: every class, to search and start without following a roadmap.
class ClassesScreen extends StatefulWidget {
  const ClassesScreen({
    super.key,
    required this.course,
    required this.progress,
  });

  final Course course;
  final ProgressStore progress;

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(_search.clear);

  /// The classes that hold all of [query], else those with most of its words.
  (List<Chapter>, List<SoonClass>) _find(String query) {
    final words = query.split(RegExp(r'\s+')).toSet();
    int score(List<String> texts) {
      final all = texts.join('\n').toLowerCase();
      if (all.contains(query)) return words.length + 1;
      return words.where(all.contains).length;
    }

    final classes = {
      // The id knows short names: "js" in "js-basics".
      for (final c in widget.course.chapters)
        c: score([
          c.id,
          c.title,
          c.description,
          for (final l in c.lessons) l.title,
        ]),
    };
    final soon = {
      for (final c in widget.course.soon) c: score([c.title, c.description]),
    };
    final best = [1, ...classes.values, ...soon.values].reduce(max);
    return (
      [
        for (final MapEntry(:key, :value) in classes.entries)
          if (value == best) key,
      ],
      [
        for (final MapEntry(:key, :value) in soon.entries)
          if (value == best) key,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final query = _search.text.trim();
    final (classes, soon) = _find(query.toLowerCase());
    final p = Theme.of(context).extension<Palette>()!;
    // Looks like a PillSwitch.
    OutlineInputBorder capsule(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: color, width: width),
    );
    return Scaffold(
      body: SafeArea(
        // Not a Center: a short list would hang halfway down the screen.
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Kelas', style: text.headlineSmall),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    // Else the keyboard returns when an opened lesson closes.
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari kelas',
                      hintStyle: text.labelLarge!.copyWith(color: p.inkMuted),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      enabledBorder: capsule(p.tileEmpty, 1),
                      focusedBorder: capsule(p.action, 2),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: 'Hapus pencarian',
                              onPressed: _clear,
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ListenableBuilder(
                    listenable: widget.progress,
                    builder: (context, _) => CardGrid(
                      cards: [
                        for (final c in classes)
                          ClassCard(
                            icon: c.icon,
                            title: c.title,
                            status: classStatus(c, widget.progress.done),
                            isNew: isNewClass(
                              widget.course,
                              c,
                              widget.progress,
                            ),
                            tag: classTag(c.id, from: 'classes'),
                            onTap: () =>
                                openClass(context, c.id, from: 'classes'),
                          ),
                        for (final c in soon)
                          ClassCard(
                            icon: c.icon,
                            title: c.title,
                            status: 'Segera hadir',
                            soon: true,
                            tag: classTag(c.title, from: 'classes'),
                            onTap: () =>
                                openClass(context, c.title, from: 'classes'),
                          ),
                      ],
                    ),
                  ),
                  if (classes.isEmpty && soon.isEmpty) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        'Belum ada kelas yang cocok dengan "$query".',
                        style: text.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _clear,
                        child: const Text('Tampilkan semua kelas'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
