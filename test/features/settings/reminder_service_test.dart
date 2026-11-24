import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/settings/domain/reminder_service.dart';

class FakeReminderGateway implements ReminderGateway {
  bool permissionGranted = true;
  String? scheduledTime;
  bool cancelled = false;
  String? token = 'fake_fcm_token';

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    scheduledTime =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  @override
  Future<void> cancelAll() async {
    cancelled = true;
  }
}

void main() {
  group('ReminderService', () {
    test('parses valid times including 00:00 and 23:59 boundaries', () {
      expect(ReminderService.parseTime('00:00'), (0, 0));
      expect(ReminderService.parseTime('23:59'), (23, 59));
      expect(ReminderService.parseTime('08:30'), (8, 30));
    });

    test('falls back to 20:00 on invalid or empty input', () {
      expect(ReminderService.parseTime(''), (20, 0));
      expect(ReminderService.parseTime('invalid'), (20, 0));
      expect(ReminderService.parseTime('25:99'), (20, 0));
    });

    test('schedules daily reminder when permission is granted', () async {
      final gateway = FakeReminderGateway();
      final service = ReminderService(gateway: gateway);

      final result = await service.enableDailyReminder('21:15');

      expect(result.enabled, isTrue);
      expect(gateway.scheduledTime, '21:15');
    });

    test('disables toggle gracefully when permission is denied', () async {
      final gateway = FakeReminderGateway()..permissionGranted = false;
      final service = ReminderService(gateway: gateway);

      final result = await service.enableDailyReminder('20:00');

      expect(result.enabled, isFalse);
      expect(result.message, isNotEmpty);
      expect(gateway.scheduledTime, isNull);
    });
  });
}
