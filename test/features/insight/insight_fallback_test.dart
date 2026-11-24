import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/insight/data/insight_repository.dart';
import 'package:mental_zen/features/insight/domain/insight_entity.dart';
import 'package:mental_zen/features/insight/domain/lexicon_scorer.dart';

class FakeCallable implements InsightCallable {
  int calls = 0;
  bool shouldTimeout = false;
  bool shouldThrow = false;
  Map<String, dynamic>? response;

  @override
  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) async {
    calls += 1;
    if (shouldTimeout) {
      await Future.delayed(const Duration(milliseconds: 80));
      throw InsightTimeoutException('Timed out');
    }
    if (shouldThrow) {
      throw Exception('HTTP 500');
    }
    return response ??
        {
          'sentiment': 0.72,
          'topics': ['academics', 'sleep'],
          'insight':
              'Great momentum today. Keep protecting your sleep schedule.',
          'confidence': 'high',
        };
  }
}

class FakeInsightStore implements InsightStore {
  final Map<String, DailyInsight> saved = {};

  @override
  Future<void> saveInsight(String uid, DailyInsight insight) async {
    saved[insight.dateKey] = insight;
  }

  @override
  Stream<List<DailyInsight>> watchInsights(String uid) {
    return Stream.value(saved.values.toList());
  }
}

void main() {
  group('LexiconScorer', () {
    test('returns 0.0 neutral score for empty text', () {
      final result = LexiconScorer.score('');
      expect(result.sentiment, 0.0);
      expect(result.confidence, 'low');
    });

    test('scores positive text positively and negative text negatively', () {
      final pos = LexiconScorer.score(
        'Feeling calm, grateful, and happy after a peaceful walk.',
      );
      final neg = LexiconScorer.score(
        'Feeling anxious, exhausted, and overwhelmed by deadlines.',
      );
      expect(pos.sentiment, greaterThan(0.2));
      expect(neg.sentiment, lessThan(-0.2));
    });

    test('applies negator and intensifier weights', () {
      final base = LexiconScorer.score('happy');
      final negated = LexiconScorer.score('not happy');
      final intensified = LexiconScorer.score('extremely happy');
      expect(negated.sentiment, lessThan(0.0));
      expect(intensified.sentiment, greaterThanOrEqualTo(base.sentiment));
      expect(intensified.sentiment, lessThanOrEqualTo(1.0));
    });

    test('strips capitalised personal names via redactPii', () {
      final scrubbed = LexiconScorer.redactPii(
        'Talked to Sarah and Michael about my exam.',
      );
      expect(scrubbed.contains('Sarah'), isFalse);
      expect(scrubbed.contains('Michael'), isFalse);
    });
  });

  group('InsightRepository fallback ladder', () {
    test(
      'skips callable and returns neutral baseline for empty text',
      () async {
        final callable = FakeCallable();
        final store = FakeInsightStore();
        final repo = InsightRepository(callable: callable, store: store);

        final result = await repo.generateAndSave(
          uid: 'u1',
          dateKey: '2026-11-20',
          mood: 3,
          text: '   ',
          recentHistory: const [],
          aiEnabled: true,
        );

        expect(callable.calls, 0);
        expect(result.baselineSentiment, 0.0);
        expect(result.isFallback, isTrue);
      },
    );

    test(
      'uses remote AI insight when callable succeeds within timeout',
      () async {
        final callable = FakeCallable();
        final store = FakeInsightStore();
        final repo = InsightRepository(callable: callable, store: store);

        final result = await repo.generateAndSave(
          uid: 'u1',
          dateKey: '2026-11-20',
          mood: 4,
          text: 'Studied hard and feeling hopeful for the exam.',
          recentHistory: const [],
          aiEnabled: true,
        );

        expect(callable.calls, 1);
        expect(result.isFallback, isFalse);
        expect(result.confidence, 'high');
        expect(result.insight.length, lessThanOrEqualTo(160));
        expect(store.saved['2026-11-20'], isNotNull);
      },
    );

    test(
      'retries once then falls back to baseline and logs non-fatal on failure',
      () async {
        final callable = FakeCallable()..shouldThrow = true;
        final store = FakeInsightStore();
        final loggedErrors = <String>[];
        final repo = InsightRepository(
          callable: callable,
          store: store,
          onNonFatalError: (err, _) => loggedErrors.add(err.toString()),
        );

        final result = await repo.generateAndSave(
          uid: 'u1',
          dateKey: '2026-11-20',
          mood: 2,
          text: 'Felt stressed and tired all afternoon.',
          recentHistory: const [],
          aiEnabled: true,
        );

        expect(callable.calls, 2);
        expect(result.isFallback, isTrue);
        expect(result.confidence, 'low');
        expect(loggedErrors.length, 1);
      },
    );
  });
}
