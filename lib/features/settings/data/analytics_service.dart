import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

abstract class TelemetrySink {
  Future<void> logEvent(String name, Map<String, Object> params);
  Future<void> recordError(Object error, StackTrace stack, {String? reason});
}

class FirebaseTelemetrySink implements TelemetrySink {
  final FirebaseAnalytics? analytics;
  final FirebaseCrashlytics? crashlytics;

  FirebaseTelemetrySink({this.analytics, this.crashlytics});

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async {
    await (analytics ?? FirebaseAnalytics.instance).logEvent(
      name: name,
      parameters: params,
    );
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    await (crashlytics ?? FirebaseCrashlytics.instance).recordError(
      error,
      stack,
      reason: reason,
    );
  }
}

class AnalyticsService {
  final TelemetrySink _sink;

  AnalyticsService({TelemetrySink? sink})
    : _sink = sink ?? FirebaseTelemetrySink();

  static const Set<String> _blockedKeys = {
    'text',
    'reflection',
    'email',
    'name',
    'phone',
    'body',
  };

  static Map<String, Object> sanitizeParams(Map<String, Object> raw) {
    final clean = <String, Object>{};
    for (final entry in raw.entries) {
      if (!_blockedKeys.contains(entry.key.toLowerCase())) {
        clean[entry.key] = entry.value;
      }
    }
    return clean;
  }

  static String charBucket(int length) {
    if (length == 0) return 'empty';
    if (length < 100) return 'short';
    if (length < 400) return 'medium';
    return 'long';
  }

  Future<void> logEntryCreated({
    required int mood,
    required int textLength,
  }) async {
    await _safeLog('entry_created', {
      'mood': mood,
      'char_bucket': charBucket(textLength),
    });
  }

  Future<void> logInsightFallback({required String reason}) async {
    await _safeLog('insight_fallback_triggered', {'reason': reason});
  }

  Future<void> logDataExported({required int entryCount}) async {
    await _safeLog('data_exported', {'entry_count': entryCount});
  }

  Future<void> recordNonFatal(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    try {
      await _sink.recordError(error, stack, reason: reason);
    } catch (_) {}
  }

  Future<void> _safeLog(String name, Map<String, Object> params) async {
    try {
      await _sink.logEvent(name, sanitizeParams(params));
    } catch (_) {}
  }
}
