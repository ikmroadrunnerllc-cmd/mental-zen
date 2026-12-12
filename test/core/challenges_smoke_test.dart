import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/core/router/home_shell.dart';
import 'package:mental_zen/features/auth/domain/auth_repository.dart';
import 'package:mental_zen/features/auth/domain/auth_state.dart';
import 'package:mental_zen/features/auth/domain/user_entity.dart';
import 'package:mental_zen/features/entries/data/entry_repository.dart';
import 'package:mental_zen/features/entries/domain/entry_controller.dart';
import 'package:mental_zen/features/entries/domain/journal_entry.dart';
import 'package:mental_zen/features/insight/data/insight_repository.dart';
import 'package:mental_zen/features/insight/domain/insight_controller.dart';
import 'package:mental_zen/features/insight/domain/insight_entity.dart';
import 'package:mental_zen/features/settings/data/remote_config_service.dart';
import 'package:mental_zen/features/settings/domain/settings_controller.dart';

class FakeAuthRepo implements AuthRepository {
  final _user = const UserEntity(uid: 'u1', email: 'student@example.edu');

  @override
  Stream<UserEntity?> get authStateChanges => Stream.value(_user);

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
  @override
  Stream<List<JournalEntry>> watchEntries(String uid) => Stream.value([
    JournalEntry(
      id: 'e1',
      mood: 4,
      text: 'Completed my lab early and felt calm.',
      createdAt: DateTime.now(),
      dateKey: JournalEntry.formatDateKey(DateTime.now()),
      baselineSentiment: 0.7,
    ),
  ]);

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

class FakeInsightStore implements InsightStore {
  @override
  Future<void> saveInsight(String uid, DailyInsight insight) async {}

  @override
  Stream<List<DailyInsight>> watchInsights(String uid) => Stream.value([
    const DailyInsight(
      dateKey: '2026-11-28',
      sentiment: 0.7,
      topics: ['academics', 'mindfulness'],
      insight: 'Notice what supported your positive energy today.',
      confidence: 'low',
      isFallback: true,
      baselineSentiment: 0.7,
    ),
  ]);
}

class FakeRemoteConfigBackend implements RemoteConfigBackend {
  @override
  Future<Map<String, dynamic>> fetchValues() async => {
    'ai_insight_enabled': true,
    'max_entry_characters': 1000,
    'prompt_version': '1.0.0',
  };
}

void main() {
  testWidgets(
    'HomeShell renders all 4 tabs cleanly at 320dp width and 2x font scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuthRepo()),
            entryRepositoryProvider.overrideWithValue(FakeEntryRepo()),
            insightRepositoryProvider.overrideWithValue(
              InsightRepository(store: FakeInsightStore()),
            ),
            remoteConfigServiceProvider.overrideWithValue(
              RemoteConfigService(backend: FakeRemoteConfigBackend()),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: const HomeShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('How are you feeling?'), findsOneWidget);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Low Confidence'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Export Journal Data (JSON)'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Export Journal Data (JSON)'), findsOneWidget);
    },
  );

  testWidgets('closing the Delete Account dialog throws no errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepo()),
          entryRepositoryProvider.overrideWithValue(FakeEntryRepo()),
          insightRepositoryProvider.overrideWithValue(
            InsightRepository(store: FakeInsightStore()),
          ),
          remoteConfigServiceProvider.overrideWithValue(
            RemoteConfigService(backend: FakeRemoteConfigBackend()),
          ),
        ],
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'DELETE');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Type DELETE to confirm.'), findsNothing);
  });
}
