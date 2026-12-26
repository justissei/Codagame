import 'package:material_ui/material_ui.dart';

import '../logic/reminder.dart';
import '../logic/streak.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../widgets/panel.dart';
import '../widgets/settings_page.dart';

/// Belajar: the daily goal and the reminder.
class LearningSettingsScreen extends StatelessWidget {
  const LearningSettingsScreen({
    super.key,
    required this.progress,
    this.reminders,
  });

  final ProgressStore progress;

  /// Null where the app can't send reminders; then there is no panel for them.
  final Reminders? reminders;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) => SettingsPage(
      title: 'Belajar',
      children: [
        _GoalPanel(progress),
        if (reminders case final reminders?)
          _ReminderPanel(progress, reminders),
      ],
    ),
  );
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
            'Dapat satu tiap $activeDaysPerFreeze hari aktif dan satu dari '
            'tiap kotak kelas. Terpakai otomatis kalau kamu bolong sehari.',
            style: text.bodySmall,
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
        child: GrowFromTap(child: child!),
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
            'Satu notifikasi sehari, dilewati kalau targetmu sudah tercapai.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 4),
          // The focus colour needs a Material of its own inside the panel.
          Material(
            type: MaterialType.transparency,
            child: Pressable(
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
