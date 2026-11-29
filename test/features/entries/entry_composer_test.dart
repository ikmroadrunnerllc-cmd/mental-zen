import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/auth/domain/auth_repository.dart';
import 'package:mental_zen/features/auth/domain/auth_state.dart';
import 'package:mental_zen/features/auth/domain/user_entity.dart';
import 'package:mental_zen/features/entries/data/entry_repository.dart';
import 'package:mental_zen/features/entries/domain/entry_controller.dart';
import 'package:mental_zen/features/entries/domain/journal_entry.dart';
import 'package:mental_zen/features/entries/ui/today_screen.dart';

class FakeAuthRepo implements AuthRepository {
  final _user = const UserEntity(uid: 'u1', email: 'test@example.com');
  final _controller = StreamController<UserEntity?>.broadcast();

  @override
  Stream<UserEntity?> get authStateChanges => _controller.stream;

  @override
  UserEntity? get currentUser => _user;

  @override
  Future<UserEntity> signInWithEmailPassword(
    String email,
    String password,
  ) async => _user;

  @override
  Future<UserEntity> signUpWithEmailPassword(
    String email,
    String password,
  ) async => _user;

  @override
  Future<UserEntity> signInWithGoogle() async => _user;

  @override
  Future<void> signOut() async {}
}

class FakeEntryRepo implements EntryRepository {
  final List<JournalEntry> items = [];
  final _controller = StreamController<List<JournalEntry>>.broadcast();
  bool simulateOffline = false;

  @override
  Stream<List<JournalEntry>> watchEntries(String uid) async* {
    yield List.unmodifiable(items);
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
      id: 'e_${items.length + 1}',
      mood: mood,
      text: text,
      createdAt: now,
      dateKey: JournalEntry.formatDateKey(now),
      isPendingSync: simulateOffline,
      baselineSentiment: baselineSentiment,
    );
    items.insert(0, entry);
    _controller.add(List.unmodifiable(items));
    return entry;
  }

  @override
  Future<void> deleteEntry(String uid, String entryId) async {
    items.removeWhere((e) => e.id == entryId);
    _controller.add(List.unmodifiable(items));
  }

  @override
  Future<void> deleteAllEntries(String uid) async {
    items.clear();
    _controller.add(const []);
  }
}

void main() {
  group('EntryValidation', () {
    test('rejects missing or out-of-range mood', () {
      expect(EntryValidation.validateMood(null), 'Please select a mood rating');
      expect(EntryValidation.validateMood(0), 'Please select a mood rating');
      expect(EntryValidation.validateMood(6), 'Please select a mood rating');
      expect(EntryValidation.validateMood(3), isNull);
    });

    test('allows 1000 characters and rejects 1001 characters', () {
      expect(EntryValidation.validateText('a' * 1000), isNull);
      expect(EntryValidation.validateText('a' * 1001), isNotNull);
    });
  });

  group('TodayScreen Entry Composer', () {
    testWidgets('blocks save when mood is not selected', (tester) async {
      final fakeEntryRepo = FakeEntryRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuthRepo()),
            entryRepositoryProvider.overrideWithValue(fakeEntryRepo),
          ],
          child: const MaterialApp(home: Scaffold(body: TodayScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Entry'));
      await tester.pump();

      expect(find.text('Please select a mood rating'), findsOneWidget);
      expect(fakeEntryRepo.items, isEmpty);
    });

    testWidgets(
      'saves valid entry and renders offline indicator when pending',
      (tester) async {
        final fakeEntryRepo = FakeEntryRepo()..simulateOffline = true;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(FakeAuthRepo()),
              entryRepositoryProvider.overrideWithValue(fakeEntryRepo),
            ],
            child: const MaterialApp(home: Scaffold(body: TodayScreen())),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('4'));
        await tester.enterText(find.byType(TextField), 'a' * 120);
        await tester.tap(find.text('Save Entry'));
        await tester.pumpAndSettle();

        expect(fakeEntryRepo.items.length, 1);
        expect(fakeEntryRepo.items.first.mood, 4);
        expect(find.text('Offline saved'), findsWidgets);
      },
    );
  });
}
