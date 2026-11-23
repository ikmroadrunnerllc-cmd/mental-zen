import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/entries/domain/streak_calculator.dart';

void main() {
  group('StreakCalculator', () {
    test('counts consecutive calendar days including today', () {
      final now = DateTime.utc(2026, 11, 20, 15, 0);
      final timestamps = [
        DateTime.utc(2026, 11, 20, 10, 0),
        DateTime.utc(2026, 11, 19, 21, 0),
        DateTime.utc(2026, 11, 18, 9, 0),
      ];

      expect(
        StreakCalculator.calculateStreak(
          timestamps,
          now: now,
          utcOffset: Duration.zero,
        ),
        3,
      );
    });

    test('counts multiple entries on the same day as 1 active day', () {
      final now = DateTime.utc(2026, 11, 20, 20, 0);
      final timestamps = [
        DateTime.utc(2026, 11, 20, 18, 0),
        DateTime.utc(2026, 11, 20, 8, 0),
        DateTime.utc(2026, 11, 19, 12, 0),
      ];

      expect(
        StreakCalculator.calculateStreak(
          timestamps,
          now: now,
          utcOffset: Duration.zero,
        ),
        2,
      );
    });

    test('handles 23:59 and 00:01 boundary across consecutive days', () {
      final now = DateTime.utc(2026, 11, 21, 0, 5);
      final timestamps = [
        DateTime.utc(2026, 11, 21, 0, 1),
        DateTime.utc(2026, 11, 20, 23, 59),
      ];

      expect(
        StreakCalculator.calculateStreak(
          timestamps,
          now: now,
          utcOffset: Duration.zero,
        ),
        2,
      );
    });

    test('resets streak to 0 when more than one calendar day is missed', () {
      final now = DateTime.utc(2026, 11, 20, 12, 0);
      final timestamps = [
        DateTime.utc(2026, 11, 18, 12, 0),
        DateTime.utc(2026, 11, 17, 12, 0),
      ];

      expect(
        StreakCalculator.calculateStreak(
          timestamps,
          now: now,
          utcOffset: Duration.zero,
        ),
        0,
      );
    });

    test('respects timezone offset when converting UTC timestamps to calendar days', () {
      final nowUtc = DateTime.utc(2026, 11, 21, 2, 0);
      final offset = const Duration(hours: -5);
      final timestamps = [
        DateTime.utc(2026, 11, 21, 1, 0),
        DateTime.utc(2026, 11, 20, 3, 0),
      ];

      expect(
        StreakCalculator.calculateStreak(
          timestamps,
          now: nowUtc,
          utcOffset: offset,
        ),
        2,
      );
    });
  });
}
