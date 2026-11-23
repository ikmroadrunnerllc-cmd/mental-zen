import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/auth_state.dart';
import '../../insight/domain/insight_controller.dart';
import '../../insight/domain/lexicon_scorer.dart';
import '../../settings/domain/settings_controller.dart';
import '../data/entry_repository.dart';
import 'journal_entry.dart';
import 'streak_calculator.dart';

final entryRepositoryProvider = Provider<EntryRepository>((ref) {
  return FirestoreEntryRepository();
});

final entriesStreamProvider = StreamProvider<List<JournalEntry>>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final authUser =
      ref.watch(authStateChangesProvider).valueOrNull ?? authRepo.currentUser;
  if (authUser == null) {
    return Stream.value(const []);
  }
  return ref.watch(entryRepositoryProvider).watchEntries(authUser.uid);
});

final currentStreakProvider = Provider<int>((ref) {
  final entries = ref.watch(entriesStreamProvider).valueOrNull ?? const [];
  return StreakCalculator.calculateStreak(
    entries.map((e) => e.createdAt).toList(),
  );
});

class EntryController extends StateNotifier<AsyncValue<void>> {
  final EntryRepository _repository;
  final Ref _ref;

  EntryController(this._repository, this._ref)
    : super(const AsyncValue.data(null));

  Future<JournalEntry?> submitEntry({
    required int? mood,
    required String text,
    int maxChars = EntryValidation.maxCharacters,
    double baselineSentiment = 0.0,
  }) async {
    final moodError = EntryValidation.validateMood(mood);
    if (moodError != null) {
      state = AsyncValue.error(moodError, StackTrace.current);
      return null;
    }

    final textError = EntryValidation.validateText(text, maxChars: maxChars);
    if (textError != null) {
      state = AsyncValue.error(textError, StackTrace.current);
      return null;
    }

    final authRepo = _ref.read(authRepositoryProvider);
    final user =
        _ref.read(authStateChangesProvider).valueOrNull ?? authRepo.currentUser;
    if (user == null) {
      state = AsyncValue.error('Please sign in first', StackTrace.current);
      return null;
    }

    final baseline = LexiconScorer.score(text);
    state = const AsyncValue.loading();
    JournalEntry? saved;
    state = await AsyncValue.guard(() async {
      saved = await _repository.saveEntry(
        uid: user.uid,
        mood: mood!,
        text: text,
        baselineSentiment: baseline.sentiment,
      );
    });
    if (saved != null) {
      unawaited(
        _ref
            .read(analyticsServiceProvider)
            .logEntryCreated(mood: mood!, textLength: text.trim().length),
      );
      final history = (_ref.read(entriesStreamProvider).valueOrNull ?? const [])
          .take(14)
          .map(
            (e) => {
              'date': e.dateKey,
              'mood': e.mood,
              'sentiment': e.baselineSentiment,
            },
          )
          .toList();
      final aiEnabled = _ref.read(effectiveAiEnabledProvider);
      unawaited(
        _dispatchInsight(
          uid: user.uid,
          dateKey: saved!.dateKey,
          mood: mood,
          text: text,
          history: history,
          aiEnabled: aiEnabled,
        ),
      );
    }
    return saved;
  }

  Future<void> _dispatchInsight({
    required String uid,
    required String dateKey,
    required int mood,
    required String text,
    required List<Map<String, dynamic>> history,
    required bool aiEnabled,
  }) async {
    try {
      await _ref
          .read(insightRepositoryProvider)
          .generateAndSave(
            uid: uid,
            dateKey: dateKey,
            mood: mood,
            text: text,
            recentHistory: history,
            aiEnabled: aiEnabled,
          );
    } catch (_) {}
  }
}

final entryControllerProvider =
    StateNotifierProvider<EntryController, AsyncValue<void>>((ref) {
      return EntryController(ref.watch(entryRepositoryProvider), ref);
    });
