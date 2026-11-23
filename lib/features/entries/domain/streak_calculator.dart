class StreakCalculator {
  static int calculateStreak(
    List<DateTime> timestamps, {
    DateTime? now,
    Duration? utcOffset,
  }) {
    if (timestamps.isEmpty) return 0;

    final reference = now ?? DateTime.now();
    final offset = utcOffset ?? reference.timeZoneOffset;

    DateTime toCalendarDay(DateTime dt) {
      final shifted = dt.toUtc().add(offset);
      return DateTime.utc(shifted.year, shifted.month, shifted.day);
    }

    final activeDays = timestamps.map(toCalendarDay).toSet();
    final today = toCalendarDay(reference);
    final yesterday = today.subtract(const Duration(days: 1));

    DateTime cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(yesterday)) {
      cursor = yesterday;
    } else {
      return 0;
    }

    var streak = 0;
    while (activeDays.contains(cursor)) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
