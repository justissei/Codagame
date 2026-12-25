import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../widgets/class_list.dart';
import '../widgets/ends.dart';
import '../widgets/panel.dart';

/// Kelas: every class, to search and start without following a roadmap.
class ClassesScreen extends StatefulWidget {
  const ClassesScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;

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
  (List<Chapter>, List<({String title, IconData icon, String description})>)
  _find(String query) {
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
    return Scaffold(
      body: SafeArea(
        // Not a Center: a short list would hang halfway down the screen.
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // Not a ListView: that drops the opened boxes once they are far off.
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
                      labelText: 'Cari kelas',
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
                  ClassList(
                    course: widget.course,
                    chapters: classes,
                    progress: widget.progress,
                    account: widget.account,
                    catalog: true,
                  ),
                  for (final (i, c) in soon.indexed) ...[
                    if (i > 0 || classes.isNotEmpty) const SizedBox(height: 12),
                    MergeSemantics(
                      child: Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ClassIcon(c.icon),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Ends(
                                    Text(c.title, style: text.titleMedium),
                                    Text('Segera hadir', style: text.bodySmall),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(c.description, style: text.bodySmall),
                          ],
                        ),
                      ),
                    ),
                  ],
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
