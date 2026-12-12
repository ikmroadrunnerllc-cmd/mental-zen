import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../entries/domain/journal_entry.dart';

abstract class AccountDeletionBackend {
  Future<void> deleteEntries(String uid);
  Future<void> deleteInsights(String uid);
  Future<void> deleteStorage(String uid);
  Future<void> deleteUserDoc(String uid);
  Future<void> deleteAuthUser();
}

class FirebaseAccountDeletionBackend implements AccountDeletionBackend {
  final FirebaseFirestore? firestore;
  final FirebaseStorage? storage;
  final FirebaseAuth? auth;

  FirebaseAccountDeletionBackend({this.firestore, this.storage, this.auth});

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _store => storage ?? FirebaseStorage.instance;
  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> ref,
  ) async {
    final snapshot = await ref.get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  @override
  Future<void> deleteEntries(String uid) async {
    await _deleteCollection(
      _db.collection('users').doc(uid).collection('entries'),
    );
  }

  @override
  Future<void> deleteInsights(String uid) async {
    await _deleteCollection(
      _db.collection('users').doc(uid).collection('insights'),
    );
  }

  @override
  Future<void> deleteStorage(String uid) async {
    final result = await _store.ref('users/$uid').listAll();
    for (final item in result.items) {
      await item.delete();
    }
  }

  @override
  Future<void> deleteUserDoc(String uid) async {
    await _db.collection('users').doc(uid).delete();
  }

  @override
  Future<void> deleteAuthUser() async {
    await _firebaseAuth.currentUser?.delete();
  }
}

class AccountService {
  final AccountDeletionBackend _backend;

  AccountService({AccountDeletionBackend? backend})
    : _backend = backend ?? FirebaseAccountDeletionBackend();

  static String buildExportJson(List<JournalEntry> entries) {
    final list = entries
        .map(
          (e) => {
            'id': e.id,
            'mood': e.mood,
            'text': e.text,
            'dateKey': e.dateKey,
            'createdAt': e.createdAt.toUtc().toIso8601String(),
            'baselineSentiment': e.baselineSentiment,
          },
        )
        .toList();
    return const JsonEncoder.withIndent('  ')
        .convert({'version': 1, 'entries': list});
  }

  Future<bool> deleteAccount({
    required String uid,
    required String confirmationText,
  }) async {
    if (confirmationText != 'DELETE') {
      return false;
    }
    await _backend.deleteEntries(uid);
    await _backend.deleteInsights(uid);
    try {
      await _backend.deleteStorage(uid);
    } on FirebaseException catch (e) {
      // No files or no bucket means there is nothing to delete.
      if (e.code != 'object-not-found') rethrow;
    }
    await _backend.deleteUserDoc(uid);
    await _backend.deleteAuthUser();
    return true;
  }
}
