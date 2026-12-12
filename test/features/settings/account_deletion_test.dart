import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/entries/domain/journal_entry.dart';
import 'package:mental_zen/features/settings/data/account_service.dart';

class FakeDeletionBackend implements AccountDeletionBackend {
  final List<String> steps = [];
  bool failAtStorage = false;
  bool storageMissing = false;

  @override
  Future<void> deleteEntries(String uid) async {
    steps.add('entries');
  }

  @override
  Future<void> deleteInsights(String uid) async {
    steps.add('insights');
  }

  @override
  Future<void> deleteStorage(String uid) async {
    if (failAtStorage) {
      throw Exception('Storage deletion failed');
    }
    if (storageMissing) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: 'object-not-found',
      );
    }
    steps.add('storage');
  }

  @override
  Future<void> deleteUserDoc(String uid) async {
    steps.add('userDoc');
  }

  @override
  Future<void> deleteAuthUser() async {
    steps.add('auth');
  }
}

void main() {
  group('AccountService Export & Deletion', () {
    test('exports empty list as valid JSON', () {
      final jsonStr = AccountService.buildExportJson(const []);
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['version'], 1);
      expect(decoded['entries'], isEmpty);
    });

    test('exports entries cleanly as JSON', () {
      final entries = [
        JournalEntry(
          id: 'e1',
          mood: 4,
          text: 'Calm evening walk',
          createdAt: DateTime.utc(2026, 11, 20, 18, 0),
          dateKey: '2026-11-20',
          baselineSentiment: 0.6,
        ),
      ];
      final decoded = jsonDecode(
        AccountService.buildExportJson(entries),
      ) as Map<String, dynamic>;
      expect((decoded['entries'] as List).length, 1);
      expect((decoded['entries'] as List).first['mood'], 4);
    });

    test('aborts deletion when confirmation text is not DELETE', () async {
      final backend = FakeDeletionBackend();
      final service = AccountService(backend: backend);

      final deleted = await service.deleteAccount(
        uid: 'u1',
        confirmationText: 'delete',
      );

      expect(deleted, isFalse);
      expect(backend.steps, isEmpty);
    });

    test('executes deletion cascade in exact order', () async {
      final backend = FakeDeletionBackend();
      final service = AccountService(backend: backend);

      final deleted = await service.deleteAccount(
        uid: 'u1',
        confirmationText: 'DELETE',
      );

      expect(deleted, isTrue);
      expect(backend.steps, [
        'entries',
        'insights',
        'storage',
        'userDoc',
        'auth',
      ]);
    });

    test('continues cascade when there are no stored files', () async {
      final backend = FakeDeletionBackend()..storageMissing = true;
      final service = AccountService(backend: backend);

      final deleted = await service.deleteAccount(
        uid: 'u1',
        confirmationText: 'DELETE',
      );

      expect(deleted, isTrue);
      expect(backend.steps, ['entries', 'insights', 'userDoc', 'auth']);
    });

    test('propagates clear error if cascade fails midway', () async {
      final backend = FakeDeletionBackend()..failAtStorage = true;
      final service = AccountService(backend: backend);

      expect(
        () => service.deleteAccount(uid: 'u1', confirmationText: 'DELETE'),
        throwsException,
      );
    });
  });
}
