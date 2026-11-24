class LexiconResult {
  final double sentiment;
  final List<String> topics;
  final String insight;
  final String confidence;

  const LexiconResult({
    required this.sentiment,
    required this.topics,
    required this.insight,
    required this.confidence,
  });
}

class LexiconScorer {
  static const Map<String, double> _stems = {
    'happy': 0.8,
    'joy': 0.85,
    'joyful': 0.85,
    'grateful': 0.8,
    'gratitude': 0.8,
    'calm': 0.7,
    'peace': 0.75,
    'peaceful': 0.75,
    'relax': 0.65,
    'relaxed': 0.7,
    'relaxing': 0.7,
    'relief': 0.7,
    'relieved': 0.75,
    'hope': 0.6,
    'hopeful': 0.7,
    'optimistic': 0.75,
    'proud': 0.8,
    'great': 0.75,
    'good': 0.6,
    'nice': 0.55,
    'love': 0.85,
    'loved': 0.85,
    'caring': 0.7,
    'support': 0.6,
    'supportive': 0.7,
    'excited': 0.8,
    'exciting': 0.75,
    'inspire': 0.7,
    'inspiring': 0.75,
    'motivated': 0.75,
    'energized': 0.75,
    'energetic': 0.7,
    'refresh': 0.65,
    'refreshed': 0.75,
    'confident': 0.75,
    'confidence': 0.7,
    'centered': 0.65,
    'laugh': 0.7,
    'laughed': 0.7,
    'smile': 0.65,
    'smiled': 0.65,
    'sunshine': 0.6,
    'bright': 0.55,
    'win': 0.75,
    'won': 0.75,
    'success': 0.8,
    'succeed': 0.75,
    'achieved': 0.75,
    'ahead': 0.5,
    'clear': 0.5,
    'cleared': 0.55,
    'helpful': 0.6,
    'helped': 0.55,
    'enjoy': 0.7,
    'enjoyed': 0.75,
    'pleasant': 0.65,
    'kind': 0.6,
    'kindness': 0.65,
    'comfort': 0.6,
    'comfortable': 0.65,
    'safe': 0.6,
    'steady': 0.5,
    'content': 0.65,
    'balanced': 0.6,
    'progress': 0.65,
    'improve': 0.6,
    'improved': 0.65,
    'better': 0.55,
    'best': 0.75,
    'wonderful': 0.85,
    'amazing': 0.85,
    'awesome': 0.8,
    'fantastic': 0.8,
    'excellent': 0.85,
    'thankful': 0.75,
    'blessed': 0.75,
    'cheerful': 0.75,
    'delighted': 0.8,
    'thrilled': 0.85,
    'satisfied': 0.65,
    'strong': 0.6,
    'healthy': 0.65,
    'rested': 0.65,
    'connected': 0.6,
    'friend': 0.5,
    'friends': 0.55,
    'fun': 0.65,
    'celebrate': 0.75,
    'celebrated': 0.75,
    'pass': 0.5,
    'passed': 0.65,
    'ready': 0.45,
    'glad': 0.7,
    'lucky': 0.6,
    'warm': 0.5,
    'focus': 0.45,
    'focused': 0.55,
    'productive': 0.65,
    'accomplished': 0.75,
    'serene': 0.75,
    'sad': -0.75,
    'unhappy': -0.75,
    'anxious': -0.75,
    'anxiety': -0.8,
    'stress': -0.7,
    'stressed': -0.75,
    'stressful': -0.75,
    'overwhelmed': -0.85,
    'overwhelming': -0.85,
    'exhausted': -0.8,
    'tired': -0.65,
    'fatigue': -0.7,
    'drained': -0.75,
    'burnout': -0.85,
    'lonely': -0.75,
    'alone': -0.55,
    'angry': -0.8,
    'anger': -0.8,
    'frustrated': -0.75,
    'frustrating': -0.75,
    'mad': -0.7,
    'upset': -0.7,
    'worried': -0.7,
    'worry': -0.65,
    'afraid': -0.75,
    'scared': -0.75,
    'fear': -0.7,
    'panic': -0.85,
    'panicked': -0.85,
    'hopeless': -0.9,
    'helpless': -0.85,
    'depressed': -0.9,
    'miserable': -0.9,
    'terrible': -0.85,
    'awful': -0.85,
    'horrible': -0.85,
    'bad': -0.6,
    'worse': -0.7,
    'worst': -0.85,
    'fail': -0.75,
    'failed': -0.8,
    'failure': -0.8,
    'mistake': -0.55,
    'regret': -0.7,
    'guilt': -0.7,
    'guilty': -0.7,
    'ashamed': -0.75,
    'embarrassed': -0.65,
    'hurt': -0.7,
    'pain': -0.75,
    'painful': -0.75,
    'cry': -0.7,
    'cried': -0.75,
    'crying': -0.75,
    'tears': -0.65,
    'hard': -0.4,
    'difficult': -0.5,
    'struggle': -0.65,
    'struggled': -0.65,
    'struggling': -0.7,
    'stuck': -0.6,
    'lost': -0.65,
    'confused': -0.55,
    'nervous': -0.6,
    'tense': -0.6,
    'restless': -0.6,
    'insomnia': -0.75,
    'sleepless': -0.75,
    'bored': -0.45,
    'empty': -0.7,
    'numb': -0.7,
    'irritable': -0.65,
    'annoyed': -0.6,
    'annoying': -0.6,
    'disappointed': -0.7,
    'disappointing': -0.7,
    'rejected': -0.8,
    'ignored': -0.65,
    'behind': -0.55,
    'late': -0.45,
    'missed': -0.55,
    'broken': -0.75,
    'sick': -0.65,
    'headache': -0.6,
    'dread': -0.75,
    'dreading': -0.75,
    'gloomy': -0.7,
    'bleak': -0.8,
    'weak': -0.55,
    'unwell': -0.65,
    'doubt': -0.55,
    'uncertain': -0.5,
    'chaos': -0.7,
    'chaotic': -0.7,
    'conflict': -0.65,
    'argue': -0.65,
    'argued': -0.65,
    'fight': -0.65,
    'sadness': -0.75,
    'grief': -0.85,
    'heavy': -0.5,
    'pressure': -0.55,
    'deadlines': -0.55,
    'deadline': -0.5,
    'hate': -0.85,
    'hated': -0.85,
  };

  static const Set<String> _negators = {
    'not',
    'never',
    'no',
    'hardly',
    'neither',
    'cannot',
    'cant',
    'dont',
    'didnt',
    'wasnt',
    'isnt',
    'wont',
    'barely',
    'seldom',
  };

  static const Set<String> _intensifiers = {
    'very',
    'extremely',
    'completely',
    'immensely',
    'really',
    'super',
    'so',
    'totally',
    'deeply',
    'quite',
    'incredibly',
  };

  static const Map<String, List<String>> _topicKeywords = {
    'academics': [
      'exam',
      'study',
      'studying',
      'studied',
      'lab',
      'paper',
      'class',
      'lecture',
      'campus',
      'assignment',
      'semester',
      'homework',
      'grade',
      'debugging',
    ],
    'sleep': ['sleep', 'bed', 'insomnia', 'sleepless', 'woke', 'nap', 'rested'],
    'relationships': [
      'friend',
      'friends',
      'family',
      'parents',
      'roommate',
      'partner',
      'talked',
    ],
    'health': [
      'run',
      'walk',
      'walked',
      'exercise',
      'headache',
      'sick',
      'dinner',
    ],
    'mindfulness': [
      'meditation',
      'meditate',
      'calm',
      'breathe',
      'peaceful',
      'grateful',
    ],
    'work': ['work', 'job', 'meeting', 'project', 'deadline', 'deadlines'],
  };

  static const Set<String> _commonSentenceStarters = {
    'I',
    'The',
    'A',
    'An',
    'Today',
    'Yesterday',
    'Tomorrow',
    'This',
    'That',
    'My',
    'We',
    'They',
    'He',
    'She',
    'It',
    'Feeling',
    'Felt',
    'Had',
    'Got',
    'Went',
    'Woke',
    'Finally',
    'Enjoyed',
    'Submitted',
    'Attended',
    'Practiced',
    'Cooking',
    'Hard',
    'Nice',
    'Talked',
    'Oh',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  };

  static String redactPii(String text) {
    var result = text.replaceAll(
      RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b'),
      '[email]',
    );
    result = result.replaceAll(
      RegExp(r'\b(?:\+?\d{1,3}[\s.-]?)?\(?\d{3}\)?[\s.-]?\d{3}[\s.-]?\d{4}\b'),
      '[phone]',
    );
    result = result.replaceAllMapped(RegExp(r'\b([A-Z][a-z]{2,})\b'), (match) {
      final word = match.group(1)!;
      if (_commonSentenceStarters.contains(word)) {
        return word;
      }
      return '[name]';
    });
    return result;
  }

  static LexiconResult score(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const LexiconResult(
        sentiment: 0.0,
        topics: ['reflection'],
        insight:
            'No text recorded yet. Add a short note to track mood patterns.',
        confidence: 'low',
      );
    }

    final normalized = trimmed.toLowerCase().replaceAll("'", '');
    final tokens = RegExp(r'[a-z]+')
        .allMatches(normalized)
        .map((m) => m.group(0)!)
        .toList();

    var totalScore = 0.0;
    var matchedCount = 0;

    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final base = _stems[token];
      if (base == null) continue;

      var weight = base;
      final prev1 = i >= 1 ? tokens[i - 1] : '';
      final prev2 = i >= 2 ? tokens[i - 2] : '';

      if (_intensifiers.contains(prev1) || _intensifiers.contains(prev2)) {
        weight *= 1.5;
      }
      if (_negators.contains(prev1) || _negators.contains(prev2)) {
        weight *= -1.0;
      }

      totalScore += weight;
      matchedCount += 1;
    }

    final double sentiment;
    if (matchedCount == 0) {
      sentiment = 0.0;
    } else {
      final avg = totalScore / matchedCount;
      sentiment = avg.clamp(-1.0, 1.0);
    }

    final topics = <String>[];
    final tokenSet = tokens.toSet();
    for (final entry in _topicKeywords.entries) {
      if (entry.value.any(tokenSet.contains)) {
        topics.add(entry.key);
      }
      if (topics.length >= 5) break;
    }
    if (topics.isEmpty) {
      topics.add('reflection');
    }

    final String insight;
    if (sentiment >= 0.25) {
      insight = 'Notice what supported your positive energy today and repeat it tomorrow.';
    } else if (sentiment <= -0.25) {
      insight = 'Take a gentle break tonight and focus on one small, manageable step.';
    } else {
      insight = 'Steady day recorded. Keep logging briefly to spot patterns over time.';
    }

    return LexiconResult(
      sentiment: double.parse(sentiment.toStringAsFixed(3)),
      topics: topics,
      insight: insight,
      confidence: 'low',
    );
  }
}
