import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../supabase/backend.dart';
import '../theme/palette.dart';
import 'forum_parts.dart';
import 'markdown_text.dart';
import 'skeleton.dart';
import 'tap_row.dart';

/// A forum screen: its title with the way back, and [child] below.
class ForumPage extends StatelessWidget {
  const ForumPage({
    super.key,
    required this.title,
    this.back = '/',
    this.action,
    required this.child,
  });

  final String title;

  /// Where the arrow leads when there is no screen under this one.
  final String back;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  spacing: 4,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Kembali',
                      // Not pop: a text being written asks first.
                      onPressed: () => context.canPop()
                          ? Navigator.maybePop(context)
                          : context.go(back),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        // One word, which large text would break in two.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ),
                    ?action,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Shows [builder] to those who joined the forum. Others get the step that is
/// missing: signing in, or the rules and a name.
class ForumGate extends StatelessWidget {
  const ForumGate({super.key, required this.forum, required this.builder});

  final Forum forum;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([forum, forum.account]),
    builder: (context, _) => forum.me != null
        ? builder(context)
        : ForumPage(
            title: 'Forum',
            child: forum.account.user == null
                ? _SignIn(available: forum.account.available)
                : forum.known
                ? _Join(forum)
                : forum.error != null
                ? ForumTrouble(forum.error!, onRetry: forum.refreshMe)
                : const ForumLoading(),
          ),
  );
}

/// Instead of the ways to write, when the owner took that away.
class NoWriting extends StatelessWidget {
  const NoWriting({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Text(
      'Izin menulismu dicabut karena melanggar aturan forum. Kamu masih '
      'bisa membaca.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

/// The boxes of a list that is on its way.
class ForumLoading extends StatelessWidget {
  const ForumLoading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat forum',
    child: Breathing(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          spacing: 12,
          children: [
            for (final height in [72.0, 104.0, 72.0, 104.0])
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: Theme.of(context).extension<Palette>()!.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Shown instead of what could not be loaded.
class ForumTrouble extends StatelessWidget {
  const ForumTrouble(this.error, {super.key, required this.onRetry});

  final BackendError error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(switch (error) {
          BackendError.offline =>
            'Nggak ada internet, jadi forum belum bisa dibuka.',
          BackendError.slow => 'Internetnya lambat, jadi forum belum terbuka.',
          _ => 'Forum lagi nggak bisa dibuka.',
        }, style: Theme.of(context).textTheme.bodyMedium),
        FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}

class _SignIn extends StatelessWidget {
  const _SignIn({required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          available
              ? 'Di forum kamu bisa bertanya waktu macet, ngobrol, dan '
                    'memamerkan mini proyek. Masuk ke akunmu dulu untuk '
                    'membaca dan menulis.'
              : 'Forum belum tersedia di versi aplikasi ini.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (available)
          FilledButton(
            onPressed: () => context.push('/auth'),
            child: const Text('Masuk ke akun'),
          ),
      ],
    ),
  );
}

/// What everyone in the forum agreed to.
class ForumRules extends StatelessWidget {
  const ForumRules({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      for (final rule in const [
        '**Sopan.** Jangan menghina atau melecehkan siapa pun.',
        '**Aman untuk semua umur.** Tidak ada isi seksual, kekerasan, atau '
            'yang melanggar hukum.',
        '**Tanpa promosi.** Jangan jualan atau menyebar iklan.',
        '**Jaga data pribadi.** Jangan tulis nomor HP, alamat, atau sekolah, '
            'punyamu atau orang lain.',
      ])
        MarkdownText(rule),
      MarkdownText(
        'Ketuk sebuah tulisan untuk melaporkannya atau memblokir penulisnya. '
        'Tulisan yang dilaporkan tiga orang disembunyikan sampai dicek.',
      ),
    ],
  );
}

class _Join extends StatefulWidget {
  const _Join(this.forum);

  final Forum forum;

  @override
  State<_Join> createState() => _JoinState();
}

class _JoinState extends State<_Join> {
  final _name = TextEditingController();
  bool _agreed = false;
  bool _busy = false;
  String? _nameError;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_busy) return;
    final name = _name.text;
    setState(() {
      _nameError = isForumName(name)
          ? null
          : 'Pakai 3 sampai 20 huruf, angka, atau garis bawah';
      _error = _agreed ? null : 'Centang dulu persetujuannya.';
    });
    if (_nameError != null || _error != null) return;
    setState(() => _busy = true);
    BackendError? problem;
    try {
      await widget.forum.join(name);
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
      problem = e.error;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (problem == BackendError.nameTaken) {
        _nameError = 'Nama itu sudah dipakai orang lain';
      } else if (problem == BackendError.other) {
        // The server keeps a few names for itself.
        _nameError = 'Nama itu nggak bisa dipakai. Coba yang lain';
      } else if (problem != null) {
        _error = forumProblem(problem);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = Theme.of(context).extension<Palette>()!;
    void agree() => setState(() {
      _agreed = !_agreed;
      _error = null;
    });
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Semantics(
            header: true,
            child: Text('Aturan forum', style: text.titleMedium),
          ),
          const ForumRules(),
          TapCard(
            label:
                'Umurku minimal 13 tahun dan aku setuju dengan aturan ini. '
                '${_agreed ? 'Dicentang' : 'Belum dicentang'}',
            onTap: agree,
            child: Row(
              spacing: 12,
              children: [
                IgnorePointer(
                  child: ExcludeFocus(
                    child: Checkbox(value: _agreed, onChanged: (_) {}),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Umurku minimal 13 tahun dan aku setuju dengan aturan ini',
                    style: text.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          TextField(
            controller: _name,
            maxLength: 20,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: [
              TextInputFormatter.withFunction(
                (_, typed) => typed.copyWith(text: typed.text.toLowerCase()),
              ),
              FilteringTextInputFormatter.allow(RegExp('[a-z0-9_]')),
            ],
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
            decoration: InputDecoration(
              labelText: 'Nama di forum',
              helperText:
                  'Dilihat semua orang dan nggak bisa diganti, jadi jangan '
                  'pakai nama asli.',
              helperMaxLines: 4,
              errorText: _nameError,
              errorMaxLines: 4,
            ),
          ),
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: text.bodyMedium!.copyWith(color: p.error),
              ),
            ),
          FilledButton(
            onPressed: _busy ? null : _join,
            child: Text(_busy ? 'Menyimpan...' : 'Masuk forum'),
          ),
        ],
      ),
    );
  }
}
