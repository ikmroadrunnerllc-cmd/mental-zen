import '../../entries/data/entry_repository.dart';
import '../../entries/domain/journal_entry.dart';

class UnauthenticatedException implements Exception {
  final String message;
  const UnauthenticatedException([this.message = 'User is not authenticated']);

  @override
  String toString() => message;
}

class HistoryRepository {
  final EntryRepository _entryRepository;

  HistoryRepository(this._entryRepository);

  Stream<List<JournalEntry>> watchHistory(String? uid) {
    if (uid == null || uid.isEmpty) {
      throw const UnauthenticatedException();
    }
    return _entryRepository.watchEntries(uid);
  }
}
