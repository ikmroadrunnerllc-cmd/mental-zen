import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/journal_entry.dart';

abstract class EntryRepository {
  Stream<List<JournalEntry>> watchEntries(String uid);
  Future<JournalEntry> saveEntry({
    required String uid,
    required int mood,
    required String text,
    double baselineSentiment = 0.0,
  });
  Future<void> deleteEntry(String uid, String entryId);
  Future<void> deleteAllEntries(String uid);
}

class FirestoreEntryRepository implements EntryRepository {
  final FirebaseFirestore _firestore;

  FirestoreEntryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _entriesRef(String uid) {
    return _firestore.collection('users').doc(uid).collection('entries');
  }

  @override
  Stream<List<JournalEntry>> watchEntries(String uid) {
    return _entriesRef(uid)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            final rawCreatedAt = data['createdAt'];
            DateTime createdAt;
            if (rawCreatedAt is Timestamp) {
              createdAt = rawCreatedAt.toDate();
            } else if (rawCreatedAt is String) {
              createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
            } else {
              createdAt = DateTime.now();
            }
            return JournalEntry(
              id: doc.id,
              mood: (data['mood'] as num?)?.toInt() ?? 3,
              text: (data['text'] as String?) ?? '',
              createdAt: createdAt,
              dateKey:
                  (data['dateKey'] as String?) ??
                  JournalEntry.formatDateKey(createdAt),
              isPendingSync: doc.metadata.hasPendingWrites,
              baselineSentiment:
                  (data['baselineSentiment'] as num?)?.toDouble() ?? 0.0,
            );
          }).toList();
        });
  }

  @override
  Future<JournalEntry> saveEntry({
    required String uid,
    required int mood,
    required String text,
    double baselineSentiment = 0.0,
  }) async {
    final now = DateTime.now();
    final dateKey = JournalEntry.formatDateKey(now);
    final docRef = _entriesRef(uid).doc();
    await docRef.set({
      'mood': mood,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'clientCreatedAt': now.toUtc().toIso8601String(),
      'dateKey': dateKey,
      'baselineSentiment': baselineSentiment,
    });
    return JournalEntry(
      id: docRef.id,
      mood: mood,
      text: text.trim(),
      createdAt: now,
      dateKey: dateKey,
      isPendingSync: true,
      baselineSentiment: baselineSentiment,
    );
  }

  @override
  Future<void> deleteEntry(String uid, String entryId) async {
    await _entriesRef(uid).doc(entryId).delete();
  }

  @override
  Future<void> deleteAllEntries(String uid) async {
    final snapshot = await _entriesRef(uid).get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }
}
