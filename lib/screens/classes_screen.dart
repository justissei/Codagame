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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final query = _search.text.trim();
    bool matches(Iterable<String> texts) =>
        texts.any((t) => t.toLowerCase().contains(query.toLowerCase()));
    final classes = [
      for (final c in widget.course.chapters)
        if (matches([c.title, c.description, ...c.lessons.map((l) => l.title)]))
          c,
    ];
    final soon = [
      for (final c in widget.course.soon)
        if (matches([c.title, c.description])) c,
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Semantics(
                  header: true,
                  child: Text('Kelas', style: text.headlineSmall),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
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
                          Ends(
                            Text(c.title, style: text.titleMedium),
                            Text('Segera hadir', style: text.bodySmall),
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
    );
  }
}
