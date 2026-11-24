class DailyInsight {
  final String dateKey;
  final double sentiment;
  final List<String> topics;
  final String insight;
  final String confidence;
  final bool isFallback;
  final double baselineSentiment;

  const DailyInsight({
    required this.dateKey,
    required this.sentiment,
    required this.topics,
    required this.insight,
    required this.confidence,
    required this.isFallback,
    required this.baselineSentiment,
  });

  Map<String, dynamic> toMap() {
    return {
      'dateKey': dateKey,
      'sentiment': sentiment,
      'topics': topics,
      'insight': insight,
      'confidence': confidence,
      'isFallback': isFallback,
      'baselineSentiment': baselineSentiment,
    };
  }

  factory DailyInsight.fromMap(String dateKey, Map<String, dynamic> map) {
    final rawTopics = map['topics'];
    final topics = rawTopics is List
        ? rawTopics.map((e) => e.toString()).take(5).toList()
        : const <String>[];
    return DailyInsight(
      dateKey: (map['dateKey'] as String?) ?? dateKey,
      sentiment: ((map['sentiment'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      topics: topics,
      insight: (map['insight'] as String?) ?? '',
      confidence: (map['confidence'] as String?) ?? 'low',
      isFallback: (map['isFallback'] as bool?) ?? true,
      baselineSentiment: ((map['baselineSentiment'] as num?)?.toDouble() ?? 0.0)
          .clamp(-1.0, 1.0),
    );
  }
}
