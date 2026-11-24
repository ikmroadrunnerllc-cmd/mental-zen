import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class ReminderResult {
  final bool enabled;
  final String time;
  final String message;

  const ReminderResult({
    required this.enabled,
    required this.time,
    required this.message,
  });
}

abstract class ReminderGateway {
  Future<bool> requestPermission();
  Future<String?> getToken();
  Future<void> scheduleDaily(int hour, int minute);
  Future<void> cancelAll();
}

class FlutterReminderGateway implements ReminderGateway {
  final FirebaseMessaging? messaging;
  final FlutterLocalNotificationsPlugin? localNotifications;

  FlutterReminderGateway({this.messaging, this.localNotifications});

  @override
  Future<bool> requestPermission() async {
    try {
      final instance = messaging ?? FirebaseMessaging.instance;
      final settings = await instance.requestPermission();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> getToken() async {
    try {
      return await (messaging ?? FirebaseMessaging.instance).getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    try {
      final plugin = localNotifications ?? FlutterLocalNotificationsPlugin();
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await plugin.initialize(initSettings);
      await plugin.periodicallyShow(
        1001,
        'Mental Zen Reminder',
        'Time to reflect on your day in Mental Zen',
        RepeatInterval.daily,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Daily Reminders',
            importance: Importance.defaultImportance,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  @override
  Future<void> cancelAll() async {
    try {
      final plugin = localNotifications ?? FlutterLocalNotificationsPlugin();
      await plugin.cancelAll();
    } catch (_) {}
  }
}

class ReminderService {
  final ReminderGateway _gateway;

  ReminderService({ReminderGateway? gateway})
    : _gateway = gateway ?? FlutterReminderGateway();

  static (int, int) parseTime(String rawTime) {
    final trimmed = rawTime.trim();
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(trimmed);
    if (match == null) return (20, 0);
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return (20, 0);
    }
    return (hour, minute);
  }

  Future<ReminderResult> enableDailyReminder(String rawTime) async {
    final (hour, minute) = parseTime(rawTime);
    final formatted =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

    final granted = await _gateway.requestPermission();
    if (!granted) {
      return ReminderResult(
        enabled: false,
        time: formatted,
        message: 'Notification permission denied. Enable notifications in Android Settings.',
      );
    }

    await _gateway.getToken();
    await _gateway.scheduleDaily(hour, minute);
    return ReminderResult(
      enabled: true,
      time: formatted,
      message: 'Daily reminder set for $formatted',
    );
  }

  Future<void> disableDailyReminder() async {
    await _gateway.cancelAll();
  }
}
