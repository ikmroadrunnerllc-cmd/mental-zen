import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/core/router/home_shell.dart';
import 'package:mental_zen/features/auth/domain/auth_repository.dart';
import 'package:mental_zen/features/auth/domain/auth_state.dart';
import 'package:mental_zen/features/auth/domain/user_entity.dart';
import 'package:mental_zen/features/auth/ui/signin_screen.dart';
import 'package:mental_zen/features/entries/data/entry_repository.dart';
import 'package:mental_zen/features/entries/domain/entry_controller.dart';
import 'package:mental_zen/features/entries/domain/journal_entry.dart';
import 'package:mental_zen/features/insight/data/insight_repository.dart';
import 'package:mental_zen/features/insight/domain/insight_controller.dart';
import 'package:mental_zen/features/insight/domain/insight_entity.dart';
import 'package:mental_zen/features/settings/data/remote_config_service.dart';
import 'package:mental_zen/features/settings/domain/settings_controller.dart';

class _ShotAuthRepo implements AuthRepository {
  final UserEntity? user;
  _ShotAuthRepo(this.user);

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

class _ShotEntryRepo implements EntryRepository {
  final List<JournalEntry> items;
  _ShotEntryRepo(this.items);

  @override
  Stream<List<JournalEntry>> watchEntries(String uid) => Stream.value(items);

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

class _ShotInsightStore implements InsightStore {
  @override
  Future<void> saveInsight(String uid, DailyInsight insight) async {}

  @override
  Stream<List<DailyInsight>> watchInsights(String uid) => Stream.value([
    const DailyInsight(
      dateKey: '2026-11-28',
      sentiment: 0.72,
      topics: ['academics', 'mindfulness', 'sleep'],
      insight: 'Notice what supported your positive energy today and repeat it tomorrow.',
      confidence: 'high',
      isFallback: false,
      baselineSentiment: 0.65,
    ),
    const DailyInsight(
      dateKey: '2026-11-27',
      sentiment: -0.35,
      topics: ['work', 'sleep'],
      insight: 'Take a gentle break tonight and focus on one small, manageable step.',
      confidence: 'low',
      isFallback: true,
      baselineSentiment: -0.35,
    ),
  ]);
}

class _ShotRemoteConfig implements RemoteConfigBackend {
  @override
  Future<Map<String, dynamic>> fetchValues() async => {
    'ai_insight_enabled': true,
    'max_entry_characters': 1000,
    'prompt_version': '1.0.0',
  };
}

Future<void> _loadFonts() async {
  final exeDir = File(Platform.resolvedExecutable).parent;
  final candidates = [
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}${Platform.pathSeparator}bin${Platform.pathSeparator}cache${Platform.pathSeparator}artifacts${Platform.pathSeparator}material_fonts',
    '${exeDir.parent.parent.path}${Platform.pathSeparator}material_fonts',
    'C:${Platform.pathSeparator}Users${Platform.pathSeparator}lolst${Platform.pathSeparator}flutter${Platform.pathSeparator}bin${Platform.pathSeparator}cache${Platform.pathSeparator}artifacts${Platform.pathSeparator}material_fonts',
  ];
  final fontsDir = candidates.firstWhere(
    (path) => Directory(path).existsSync(),
    orElse: () => '',
  );
  if (fontsDir.isEmpty) return;

  Future<void> loadFont(String family, List<String> files) async {
    final loader = FontLoader(family);
    var loaded = false;
    for (final name in files) {
      final file = File('$fontsDir${Platform.pathSeparator}$name');
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        loaded = true;
      }
    }
    if (loaded) {
      await loader.load();
    }
  }

  await loadFont('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await loadFont('MaterialIcons', ['materialicons-regular.otf']);
}

ThemeData _theme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Roboto',
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.grey.shade800,
    brightness: Brightness.light,
  ),
);

void main() {
  final now = DateTime.now();
  final fixedTime = DateTime(now.year, now.month, now.day, 14, 30);
  final sampleEntries = [
    JournalEntry(
      id: '1',
      mood: 4,
      text: 'Walked to campus in the sunshine and finished my lab ahead of schedule.',
      createdAt: fixedTime,
      dateKey: JournalEntry.formatDateKey(fixedTime),
      baselineSentiment: 0.7,
    ),
    JournalEntry(
      id: '2',
      mood: 3,
      text: 'Long study afternoon, a bit tired but ready for tomorrow.',
      createdAt: fixedTime.subtract(const Duration(days: 1)),
      dateKey: JournalEntry.formatDateKey(
        fixedTime.subtract(const Duration(days: 1)),
      ),
      baselineSentiment: 0.1,
    ),
  ];

  setUpAll(_loadFonts);

  testWidgets('captures SignInScreen screenshot', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_ShotAuthRepo(null)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(),
          home: const SignInScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/01-signin.png'),
    );
  });

  testWidgets('captures HomeShell screen screenshots', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _ShotAuthRepo(
              const UserEntity(uid: 'u1', email: 'student@example.edu'),
            ),
          ),
          entryRepositoryProvider.overrideWithValue(
            _ShotEntryRepo(sampleEntries),
          ),
          insightRepositoryProvider.overrideWithValue(
            InsightRepository(store: _ShotInsightStore()),
          ),
          remoteConfigServiceProvider.overrideWithValue(
            RemoteConfigService(backend: _ShotRemoteConfig()),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/02-today.png'),
    );

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/03-history.png'),
    );

    await tester.tap(find.textContaining('Walked to campus'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/04-entry-detail.png'),
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/05-insights.png'),
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/06-settings.png'),
    );
  });
}
