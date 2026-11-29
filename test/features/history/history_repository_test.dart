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
import 'package:mental_zen/features/history/data/history_repository.dart';
import 'package:mental_zen/features/history/ui/history_screen.dart';

class FakeAuthRepo implements AuthRepository {
  final UserEntity? user;
  FakeAuthRepo(this.user);

  @override
  Stream<UserEntity?> get authStateChanges => Stream.value(user);

  @override
  UserEntity? get currentUser => user;

  @override
  Future<UserEntity> signInWithEmailPassword(
    String email,
    String password,
  ) async => user!;

  @override
  Future<UserEntity> signUpWithEmailPassword(
    String email,
    String password,
  ) async => user!;

  @override
  Future<UserEntity> signInWithGoogle() async => user!;

  @override
  Future<void> signOut() async {}
}

class FakeEntryRepo implements EntryRepository {
  final List<JournalEntry> items;
  final bool shouldError;

  FakeEntryRepo(this.items, {this.shouldError = false});

  @override
  Stream<List<JournalEntry>> watchEntries(String uid) {
    if (shouldError) {
      return Stream.error(Exception('network error'));
    }
    return Stream.value(items);
  }

  @override
  Future<JournalEntry> saveEntry({
    required String uid,
    required int mood,
    required String text,
    double baselineSentiment = 0.0,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteEntry(String uid, String entryId) async {}

  @override
  Future<void> deleteAllEntries(String uid) async {}
}

void main() {
  group('HistoryRepository', () {
    test('throws UnauthenticatedException when uid is null or empty', () {
      final repo = HistoryRepository(FakeEntryRepo(const []));
      expect(
        () => repo.watchHistory(null),
        throwsA(isA<UnauthenticatedException>()),
      );
      expect(
        () => repo.watchHistory(''),
        throwsA(isA<UnauthenticatedException>()),
      );
    });
  });

  group('HistoryScreen', () {
    testWidgets('renders empty state when no entries exist', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepo(const UserEntity(uid: 'u1', email: 'a@b.com')),
            ),
            entryRepositoryProvider.overrideWithValue(FakeEntryRepo(const [])),
          ],
          child: const MaterialApp(home: Scaffold(body: HistoryScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No journal entries yet'), findsOneWidget);
    });

    testWidgets('renders error banner with Retry button on stream failure', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepo(const UserEntity(uid: 'u1', email: 'a@b.com')),
            ),
            entryRepositoryProvider.overrideWithValue(
              FakeEntryRepo(const [], shouldError: true),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: HistoryScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load history'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('filters by mood and opens EntryDetailScreen on tap', (
      tester,
    ) async {
      final entries = [
        JournalEntry(
          id: '1',
          mood: 5,
          text: 'Great morning walk outside',
          createdAt: DateTime(2026, 11, 20, 9),
          dateKey: '2026-11-20',
          baselineSentiment: 0.7,
        ),
        JournalEntry(
          id: '2',
          mood: 2,
          text: 'Tough afternoon study session',
          createdAt: DateTime(2026, 11, 19, 14),
          dateKey: '2026-11-19',
          baselineSentiment: -0.4,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepo(const UserEntity(uid: 'u1', email: 'a@b.com')),
            ),
            entryRepositoryProvider.overrideWithValue(FakeEntryRepo(entries)),
          ],
          child: const MaterialApp(home: Scaffold(body: HistoryScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Great morning walk outside'), findsOneWidget);
      expect(find.text('Tough afternoon study session'), findsOneWidget);

      await tester.tap(find.text('Mood 5'));
      await tester.pumpAndSettle();

      expect(find.text('Great morning walk outside'), findsOneWidget);
      expect(find.text('Tough afternoon study session'), findsNothing);

      await tester.tap(find.text('Great morning walk outside'));
      await tester.pumpAndSettle();

      expect(find.text('Entry Detail'), findsOneWidget);
      expect(find.text('5 / 5 - Great'), findsOneWidget);
    });
  });
}
