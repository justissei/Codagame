import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminder.dart';

/// [Reminders] through Android's notifications.
class PhoneReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );

  @override
  Future<bool> allow() async {
    await _ready;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> isAllowed() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<void> schedule(List<DateTime> times) async {
    await _ready;
    await _plugin.cancelAll();
    for (final (id, at) in times.indexed) {
      await _plugin.zonedSchedule(
        id: id,
        title: 'Kodelima',
        body: 'Waktunya belajar sebentar?',
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Pengingat harian',
            // Gone before the next one, so ignored reminders don't pile up.
            timeoutAfter: const Duration(hours: 12).inMilliseconds,
          ),
        ),
        // Exact alarms need one more permission. These may be up to an
        // hour late, which is fine.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
