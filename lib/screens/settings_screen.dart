import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/reminder.dart';
import '../logic/rewards.dart';
import '../logic/streak.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../widgets/editor_sample.dart';
import '../widgets/panel.dart';
import '../widgets/unsent_dialog.dart';

/// Pengaturan: the account, the name, the daily goal, the reminder and the
/// editor's colours.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.progress,
    required this.account,
    this.reminders,
  });

  final ProgressStore progress;
  final AccountSync account;

  /// Null where the app can't send reminders; then there is no panel for them.
  final Reminders? reminders;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          // Not a ListView: that drops a half-typed name once it scrolls away.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Pengaturan',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (account.available) ...[
                  const SizedBox(height: 24),
                  ListenableBuilder(
                    listenable: account,
                    builder: (context, _) => _AccountPanel(account),
                  ),
                  const SizedBox(height: 12),
                ] else
                  const SizedBox(height: 24),
                ListenableBuilder(
                  listenable: progress,
                  builder: (context, _) => _NamePanel(progress.name, progress),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: progress,
                  builder: (context, _) => _GoalPanel(progress),
                ),
                const SizedBox(height: 12),
                if (reminders case final reminders?) ...[
                  ListenableBuilder(
                    listenable: progress,
                    builder: (context, _) =>
                        _ReminderPanel(progress, reminders),
                  ),
                  const SizedBox(height: 12),
                ],
                ListenableBuilder(
                  listenable: progress,
                  builder: (context, _) => _ThemePanel(progress),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _AccountPanel extends StatefulWidget {
  const _AccountPanel(this.account);

  final AccountSync account;

  @override
  State<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<_AccountPanel> {
  bool _leaving = false;

  Future<void> _signOut() async {
    final account = widget.account;
    setState(() => _leaving = true);
    if (!await account.signOut() &&
        mounted &&
        await confirmDiscardUnsent(
          context,
          account.unsent,
          confirm: 'Tetap keluar',
        )) {
      await account.signOut(discardUnsent: true);
    }
    if (mounted) setState(() => _leaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final text = Theme.of(context).textTheme;
    final unsent = account.unsent;

    final (title, body, signIn) = switch (account) {
      AccountSync(signedIn: false) => (
        'Progresmu baru ada di perangkat ini',
        'Masuk pakai email biar ikut ke HP lain.',
        'Masuk',
      ),
      AccountSync(sessionEnded: true) => (
        'Sesimu habis',
        'Masuk lagi biar progres barumu ikut terkirim. '
            'Pelajaran tetap bisa dibuka.',
        'Masuk lagi',
      ),
      _ => (
        account.email ?? 'Akunmu',
        unsent > 0
            ? '$unsent pelajaran belum terkirim. Nanti dicoba lagi sendiri.'
            : account.failed
            ? 'Belum tersambung. Nanti dicoba lagi sendiri.'
            : 'Semua progres tersimpan',
        null,
      ),
    };

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(body, style: text.bodyMedium),
          if (signIn != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push('/auth'),
              child: Text(signIn),
            ),
          ],
          if (account.signedIn) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _leaving ? null : _signOut,
                child: Text(_leaving ? 'Sebentar...' : 'Keluar'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NamePanel extends StatefulWidget {
  const _NamePanel(this.name, this.progress);

  final String name;
  final ProgressStore progress;

  @override
  State<_NamePanel> createState() => _NamePanelState();
}

class _NamePanelState extends State<_NamePanel> {
  late final _field = TextEditingController(text: widget.name);

  @override
  void didUpdateWidget(_NamePanel old) {
    super.didUpdateWidget(old);
    // A name from the account must not wipe what is being typed.
    if (widget.name != old.name && _field.text == old.name) {
      _field.text = widget.name;
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final name = cleanName(_field.text);
    _field.text = name;
    FocusScope.of(context).unfocus();
    widget.progress.setName(name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Nama', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Dipakai untuk menyapamu di Beranda. Boleh dikosongkan.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _field,
            style: text.bodyMedium,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            decoration: const InputDecoration(labelText: 'Nama panggilan'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: _field,
            builder: (context, _) {
              final saved = cleanName(_field.text) == widget.name;
              return FilledButton(
                onPressed: saved ? null : _save,
                child: Text(
                  saved && widget.name.isNotEmpty ? 'Tersimpan' : 'Simpan',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReminderPanel extends StatefulWidget {
  const _ReminderPanel(this.progress, this.reminders);

  final ProgressStore progress;
  final Reminders reminders;

  @override
  State<_ReminderPanel> createState() => _ReminderPanelState();
}

class _ReminderPanelState extends State<_ReminderPanel> {
  bool _busy = false;
  bool _refused = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Notifications can be turned off, or back on, in the phone's settings.
  Future<void> _check() async {
    if (widget.progress.reminder == null && !_refused) return;
    try {
      final allowed = await widget.reminders.isAllowed();
      if (mounted) setState(() => _refused = !allowed);
    } catch (e) {
      debugPrint('Notifications are unavailable: $e');
    }
  }

  Future<void> _turnOn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _refused = false;
    });
    var allowed = false;
    try {
      allowed = await widget.reminders.allow();
    } catch (e) {
      debugPrint('Notifications are unavailable: $e');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _refused = !allowed;
    });
    if (allowed) await _pickTime();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOf(widget.progress.reminder ?? 19 * 60),
      initialEntryMode: TimePickerEntryMode.dialOnly,
      helpText: 'Pilih jam',
      cancelText: 'Batal',
      confirmText: 'Simpan',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      await widget.progress.setReminder(picked.hour * 60 + picked.minute);
    }
  }

  static TimeOfDay _timeOf(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reminder = widget.progress.reminder;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Pengingat harian', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Satu notifikasi sehari di jam pilihanmu. Kalau target hari itu '
            'sudah tercapai, pengingatnya dilewati.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 4),
          // The ripple needs a Material of its own inside the panel.
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              value: reminder != null,
              contentPadding: EdgeInsets.zero,
              title: Text(
                reminder == null
                    ? 'Ingatkan aku'
                    : 'Sekitar jam ${clock(reminder)}',
                style: text.bodyMedium,
              ),
              onChanged: (on) =>
                  on ? _turnOn() : widget.progress.setReminder(null),
            ),
          ),
          if (reminder != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _pickTime,
                child: const Text('Ganti jam'),
              ),
            ),
          if (_refused)
            Semantics(
              liveRegion: true,
              child: Text(
                'Notifikasi belum diizinkan. Buka pengaturan HP, pilih '
                'Kodelima, nyalakan notifikasinya, lalu balik ke sini.',
                style: text.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalPanel extends StatelessWidget {
  const _GoalPanel(this.progress);

  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Target harian', style: text.titleMedium),
          const SizedBox(height: 4),
          Text('Berapa pelajaran sehari?', style: text.bodyMedium),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (var n = 1; n <= 5; n++)
                ButtonSegment(
                  value: n,
                  label: Text('$n', semanticsLabel: '$n pelajaran'),
                ),
            ],
            selected: {progress.goal},
            onSelectionChanged: (picked) => progress.setGoal(picked.single),
          ),
          const SizedBox(height: 16),
          Text(
            'Pelindung streak: ${progress.streak.freezes} dari $maxFreezes. '
            'Kamu dapat satu tiap $activeDaysPerFreeze hari aktif. Kalau '
            'bolong sehari, satu terpakai otomatis.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ThemePanel extends StatelessWidget {
  const _ThemePanel(this.progress);

  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final won = Reward.values.where(
      (r) => progress.openedBoxes.contains(r.chapterId),
    );
    // A radio's value can't be null, so the standard theme is ''.
    Widget option(String id, String name, Reward? reward) =>
        RadioListTile<String>(
          value: id,
          contentPadding: EdgeInsets.zero,
          horizontalTitleGap: 8,
          title: Text(name, style: text.bodyMedium),
          // Large text needs the room for the name.
          secondary: MediaQuery.withNoTextScaling(
            child: EditorSample('<h1>', reward: reward),
          ),
        );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tema editor', style: text.titleMedium),
          const SizedBox(height: 4),
          if (won.isEmpty)
            Text(
              'Tema baru ada di kotak hadiah tiap bab. Kotaknya terbuka '
              'setelah semua pelajaran di bab itu selesai.',
              style: text.bodyMedium,
            )
          else ...[
            Text('Warna untuk editor kode', style: text.bodyMedium),
            const SizedBox(height: 4),
            RadioGroup<String>(
              groupValue: progress.editorTheme ?? '',
              onChanged: (id) =>
                  progress.setEditorTheme(id!.isEmpty ? null : id),
              // The ripple needs a Material of its own inside the panel.
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    option('', 'Bawaan', null),
                    for (final r in won) option(r.chapterId, r.themeName, r),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
