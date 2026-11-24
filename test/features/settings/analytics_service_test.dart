import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/settings/data/analytics_service.dart';

class FakeTelemetrySink implements TelemetrySink {
  final List<(String, Map<String, Object>)> events = [];
  final List<String> errors = [];
  bool shouldThrow = false;

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async {
    if (shouldThrow) throw Exception('Telemetry offline');
    events.add((name, params));
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    if (shouldThrow) throw Exception('Crashlytics offline');
    errors.add('${reason ?? ''}:$error');
  }
}

void main() {
  group('AnalyticsService', () {
    test('logs entry_created with sanitized mood and length bucket', () async {
      final sink = FakeTelemetrySink();
      final service = AnalyticsService(sink: sink);

      await service.logEntryCreated(mood: 4, textLength: 140);

      expect(sink.events.length, 1);
      expect(sink.events.first.$1, 'entry_created');
      expect(sink.events.first.$2['mood'], 4);
      expect(sink.events.first.$2['char_bucket'], 'medium');
    });

    test('strips disallowed PII keys from custom parameters', () {
      final sanitized = AnalyticsService.sanitizeParams({
        'mood': 3,
        'text': 'Secret journal text',
        'email': 'student@example.edu',
        'char_bucket': 'short',
      });

      expect(sanitized.containsKey('text'), isFalse);
      expect(sanitized.containsKey('email'), isFalse);
      expect(sanitized['mood'], 3);
      expect(sanitized['char_bucket'], 'short');
    });

    test('swallows sink errors safely without crashing', () async {
      final sink = FakeTelemetrySink()..shouldThrow = true;
      final service = AnalyticsService(sink: sink);

      await service.logDataExported(entryCount: 5);
      await service.recordNonFatal(Exception('AI timeout'), StackTrace.current);
    });
  });
}
