import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/domain/user_entity.dart';
import '../../features/entries/data/entry_repository.dart';
import '../../features/entries/domain/entry_controller.dart';
import '../../features/entries/domain/journal_entry.dart';
import '../../features/insight/data/insight_repository.dart';
import '../../features/insight/domain/insight_controller.dart';
import '../../features/insight/domain/insight_entity.dart';
import '../../features/settings/data/analytics_service.dart';
import '../../features/settings/data/remote_config_service.dart';
import '../../features/settings/domain/settings_controller.dart';

class _DemoAuthRepository implements AuthRepository {
  final _controller = StreamController<UserEntity?>.broadcast();
  UserEntity? _user;

  @override
  Stream<UserEntity?> get authStateChanges => _controller.stream;

  @override
  UserEntity? get currentUser => _user;

  @override
  Future<UserEntity> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    _user = UserEntity(uid: 'demo_user', email: email);
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<UserEntity> signUpWithEmailPassword(
    String email,
    String password,
  ) async {
    return signInWithEmailPassword(email, password);
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    return signInWithEmailPassword('student@gmail.com', 'google_oauth');
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }
}

class _DemoEntryRepository implements EntryRepository {
  final _controller = StreamController<List<JournalEntry>>.broadcast();
  late final List<JournalEntry> _entries;

  _DemoEntryRepository() {
    final now = DateTime.now();
    _entries = [
      JournalEntry(
        id: 'demo_1',
        mood: 4,
        text: 'Completed lab work early and enjoyed an evening walk.',
        createdAt: now.subtract(const Duration(days: 1)),
        dateKey: JournalEntry.formatDateKey(
          now.subtract(const Duration(days: 1)),
        ),
        baselineSentiment: 0.72,
      ),
      JournalEntry(
        id: 'demo_2',
        mood: 3,
        text: 'Long afternoon studying for midterms, feeling steady.',
        createdAt: now.subtract(const Duration(days: 2)),
        dateKey: JournalEntry.formatDateKey(
          now.subtract(const Duration(days: 2)),
        ),
        baselineSentiment: 0.15,
      ),
      JournalEntry(
        id: 'demo_3',
        mood: 5,
        text: 'Got great feedback on my project presentation and slept well.',
        createdAt: now.subtract(const Duration(days: 4)),
        dateKey: JournalEntry.formatDateKey(
          now.subtract(const Duration(days: 4)),
        ),
        baselineSentiment: 0.85,
      ),
      JournalEntry(
        id: 'demo_4',
        mood: 2,
        text: 'Stressed about two overlapping deadlines, took a short break.',
        createdAt: now.subtract(const Duration(days: 5)),
        dateKey: JournalEntry.formatDateKey(
          now.subtract(const Duration(days: 5)),
        ),
        baselineSentiment: -0.45,
      ),
      JournalEntry(
        id: 'demo_5',
        mood: 1,
        text: 'Exhausted after an all-nighter debugging a build issue.',
        createdAt: now.subtract(const Duration(days: 6)),
        dateKey: JournalEntry.formatDateKey(
          now.subtract(const Duration(days: 6)),
        ),
        baselineSentiment: -0.78,
      ),
    ];
  }

  @override
  Stream<List<JournalEntry>> watchEntries(String uid) async* {
    yield List.unmodifiable(_entries);
    yield* _controller.stream;
  }

  @override
  Future<JournalEntry> saveEntry({
    required String uid,
    required int mood,
    required String text,
    double baselineSentiment = 0.0,
  }) async {
    final now = DateTime.now();
    final entry = JournalEntry(
      id: 'demo_${_entries.length + 1}',
      mood: mood,
      text: text.trim(),
      createdAt: now,
      dateKey: JournalEntry.formatDateKey(now),
      baselineSentiment: baselineSentiment,
    );
    _entries.insert(0, entry);
    _controller.add(List.unmodifiable(_entries));
    return entry;
  }

  @override
  Future<void> deleteEntry(String uid, String entryId) async {
    _entries.removeWhere((e) => e.id == entryId);
    _controller.add(List.unmodifiable(_entries));
  }

  @override
  Future<void> deleteAllEntries(String uid) async {
    _entries.clear();
    _controller.add(const []);
  }
}

class _DemoInsightStore implements InsightStore {
  final _controller = StreamController<List<DailyInsight>>.broadcast();
  final List<DailyInsight> _items = [
    const DailyInsight(
      dateKey: '2026-11-28',
      sentiment: 0.72,
      topics: ['academics', 'health'],
      insight: 'Great balance between focus and outdoor breaks yesterday.',
      confidence: 'high',
      isFallback: false,
      baselineSentiment: 0.72,
    ),
    const DailyInsight(
      dateKey: '2026-11-27',
      sentiment: 0.15,
      topics: ['academics'],
      insight: 'Steady study session logged. Keep pacing your breaks.',
      confidence: 'low',
      isFallback: true,
      baselineSentiment: 0.15,
    ),
    const DailyInsight(
      dateKey: '2026-11-25',
      sentiment: 0.85,
      topics: ['academics', 'sleep'],
      insight: 'Good rest aligned with your highest mood this week.',
      confidence: 'high',
      isFallback: false,
      baselineSentiment: 0.85,
    ),
    const DailyInsight(
      dateKey: '2026-11-24',
      sentiment: -0.45,
      topics: ['work'],
      insight: 'Take a gentle break tonight and focus on one small step.',
      confidence: 'low',
      isFallback: true,
      baselineSentiment: -0.45,
    ),
  ];

  @override
  Future<void> saveInsight(String uid, DailyInsight insight) async {
    _items.removeWhere((i) => i.dateKey == insight.dateKey);
    _items.insert(0, insight);
    _controller.add(List.unmodifiable(_items));
  }

  @override
  Stream<List<DailyInsight>> watchInsights(String uid) async* {
    yield List.unmodifiable(_items);
    yield* _controller.stream;
  }
}

class _DemoInsightCallable implements InsightCallable {
  @override
  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) async {
    throw Exception('Offline demo fallback');
  }
}

class _DemoRemoteConfigBackend implements RemoteConfigBackend {
  @override
  Future<Map<String, dynamic>> fetchValues() async => {
    'ai_insight_enabled': true,
    'max_entry_characters': 1000,
    'prompt_version': '1.0.0',
  };
}

class _DemoTelemetrySink implements TelemetrySink {
  @override
  Future<void> logEvent(String name, Map<String, Object> params) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {}
}

List<Override> buildDemoOverrides() {
  return [
    authRepositoryProvider.overrideWithValue(_DemoAuthRepository()),
    entryRepositoryProvider.overrideWithValue(_DemoEntryRepository()),
    insightRepositoryProvider.overrideWithValue(
      InsightRepository(
        callable: _DemoInsightCallable(),
        store: _DemoInsightStore(),
      ),
    ),
    remoteConfigServiceProvider.overrideWithValue(
      RemoteConfigService(backend: _DemoRemoteConfigBackend()),
    ),
    analyticsServiceProvider.overrideWithValue(
      AnalyticsService(sink: _DemoTelemetrySink()),
    ),
  ];
}
