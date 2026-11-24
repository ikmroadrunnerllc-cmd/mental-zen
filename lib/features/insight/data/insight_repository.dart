import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../domain/insight_entity.dart';
import '../domain/lexicon_scorer.dart';

class InsightTimeoutException implements Exception {
  final String message;
  const InsightTimeoutException(this.message);

  @override
  String toString() => message;
}

abstract class InsightCallable {
  Future<Map<String, dynamic>> call(Map<String, dynamic> payload);
}

class FirebaseInsightCallable implements InsightCallable {
  final FirebaseFunctions? functions;

  FirebaseInsightCallable({this.functions});

  @override
  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) async {
    final callable = (functions ?? FirebaseFunctions.instance).httpsCallable(
      'generateDailyInsight',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 4)),
    );
    final result = await callable.call<dynamic>(payload);
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw Exception('Invalid callable response payload');
  }
}

abstract class InsightStore {
  Future<void> saveInsight(String uid, DailyInsight insight);
  Stream<List<DailyInsight>> watchInsights(String uid);
}

class FirestoreInsightStore implements InsightStore {
  final FirebaseFirestore? firestore;

  FirestoreInsightStore({this.firestore});

  CollectionReference<Map<String, dynamic>> _insightsRef(String uid) {
    return (firestore ?? FirebaseFirestore.instance)
        .collection('users')
        .doc(uid)
        .collection('insights');
  }

  @override
  Future<void> saveInsight(String uid, DailyInsight insight) async {
    await _insightsRef(uid)
        .doc(insight.dateKey)
        .set({...insight.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
  }

  @override
  Stream<List<DailyInsight>> watchInsights(String uid) {
    return _insightsRef(uid)
        .orderBy('dateKey', descending: true)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map((doc) => DailyInsight.fromMap(doc.id, doc.data()))
              .toList();
        });
  }
}

class InsightRepository {
  final InsightCallable _callable;
  final InsightStore _store;
  final Duration timeout;
  final void Function(Object error, StackTrace stack)? onNonFatalError;

  InsightRepository({
    InsightCallable? callable,
    InsightStore? store,
    this.timeout = const Duration(seconds: 4),
    this.onNonFatalError,
  }) : _callable = callable ?? FirebaseInsightCallable(),
       _store = store ?? FirestoreInsightStore();

  Stream<List<DailyInsight>> watchInsights(String uid) {
    return _store.watchInsights(uid);
  }

  Future<DailyInsight> generateAndSave({
    required String uid,
    required String dateKey,
    required int mood,
    required String text,
    required List<Map<String, dynamic>> recentHistory,
    required bool aiEnabled,
  }) async {
    final baseline = LexiconScorer.score(text);
    final fallbackInsight = DailyInsight(
      dateKey: dateKey,
      sentiment: baseline.sentiment,
      topics: baseline.topics,
      insight: baseline.insight,
      confidence: 'low',
      isFallback: true,
      baselineSentiment: baseline.sentiment,
    );

    await _store.saveInsight(uid, fallbackInsight);

    if (!aiEnabled || text.trim().isEmpty) {
      return fallbackInsight;
    }

    final sanitized = LexiconScorer.redactPii(text.trim());
    final trimmedText = sanitized.length > 1000
        ? sanitized.substring(0, 1000)
        : sanitized;
    final payload = {
      'text': trimmedText,
      'mood': mood,
      'recentHistory': recentHistory.take(14).toList(),
    };

    Object? lastError;
    StackTrace lastStack = StackTrace.current;

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final raw = await _callable.call(payload).timeout(timeout);
        final confidence = (raw['confidence'] as String?) ?? 'low';
        final rawInsight = ((raw['insight'] as String?) ?? '').trim();
        if (confidence == 'low' || rawInsight.isEmpty) {
          return fallbackInsight;
        }
        final trimmedInsight = rawInsight.length > 160
            ? rawInsight.substring(0, 160)
            : rawInsight;
        final rawTopics = raw['topics'];
        final topics = rawTopics is List
            ? rawTopics.map((e) => e.toString().toLowerCase()).take(5).toList()
            : baseline.topics;
        final aiInsight = DailyInsight(
          dateKey: dateKey,
          sentiment:
              ((raw['sentiment'] as num?)?.toDouble() ?? baseline.sentiment)
                  .clamp(-1.0, 1.0),
          topics: topics,
          insight: trimmedInsight,
          confidence: confidence,
          isFallback: false,
          baselineSentiment: baseline.sentiment,
        );
        await _store.saveInsight(uid, aiInsight);
        return aiInsight;
      } catch (e, stack) {
        lastError = e;
        lastStack = stack;
      }
    }

    if (lastError != null) {
      onNonFatalError?.call(lastError, lastStack);
    }
    return fallbackInsight;
  }
}
