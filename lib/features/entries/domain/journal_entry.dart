class JournalEntry {
  final String id;
  final int mood;
  final String text;
  final DateTime createdAt;
  final String dateKey;
  final bool isPendingSync;
  final double baselineSentiment;

  const JournalEntry({
    required this.id,
    required this.mood,
    required this.text,
    required this.createdAt,
    required this.dateKey,
    this.isPendingSync = false,
    this.baselineSentiment = 0.0,
  });

  static String formatDateKey(DateTime date) {
    final local = date.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String moodLabel(int mood) {
    switch (mood) {
      case 1:
        return 'Very Low';
      case 2:
        return 'Low';
      case 3:
        return 'Okay';
      case 4:
        return 'Good / Calm';
      case 5:
        return 'Great';
      default:
        return '';
    }
  }
}

class EntryValidation {
  static const int maxCharacters = 1000;

  static String? validateMood(int? mood) {
    if (mood == null || mood < 1 || mood > 5) {
      return 'Please select a mood rating';
    }
    return null;
  }

  static String? validateText(String text, {int maxChars = maxCharacters}) {
    if (text.length > maxChars) {
      return 'Reflection cannot exceed $maxChars characters';
    }
    return null;
  }
}
