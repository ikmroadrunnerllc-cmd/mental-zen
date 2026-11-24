import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/insight/domain/lexicon_scorer.dart';

int _toCategory(double sentiment) {
  if (sentiment >= 0.15) return 1;
  if (sentiment <= -0.15) return -1;
  return 0;
}

double _cohensKappa(List<int> truth, List<int> pred) {
  const labels = [-1, 0, 1];
  final n = truth.length;
  var agree = 0;
  for (var i = 0; i < n; i++) {
    if (truth[i] == pred[i]) agree += 1;
  }
  final po = agree / n;
  var pe = 0.0;
  for (final c in labels) {
    final pTruth = truth.where((v) => v == c).length / n;
    final pPred = pred.where((v) => v == c).length / n;
    pe += pTruth * pPred;
  }
  if (pe == 1.0) return 1.0;
  return (po - pe) / (1.0 - pe);
}

void main() {
  test('evaluates all 30 entries in assets/eval/entries.json', () {
    final raw = File('assets/eval/entries.json').readAsStringSync();
    final items = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    expect(items.length, 30);

    final truth = <int>[];
    final pred = <int>[];
    final misses = <String>[];

    for (final item in items) {
      final label = (item['label'] as num).toInt();
      final result = LexiconScorer.score(item['text'] as String);
      final category = _toCategory(result.sentiment);
      truth.add(label);
      pred.add(category);
      if (category != label) {
        misses.add(
          '${item['id']}(probe=${item['probe']}, truth=$label, pred=$category)',
        );
      }
    }

    final correct = List.generate(
      truth.length,
      (i) => truth[i] == pred[i],
    ).where((v) => v).length;
    final accuracy = correct / truth.length;
    final kappa = _cohensKappa(truth, pred);

    printOnFailure('Eval misses: $misses');
    expect(accuracy, greaterThan(0.5));
    expect(kappa, greaterThan(0.2));
  });
}
