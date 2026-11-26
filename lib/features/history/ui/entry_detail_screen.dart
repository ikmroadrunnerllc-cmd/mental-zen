import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../auth/domain/auth_state.dart';
import '../../entries/domain/entry_controller.dart';
import '../../entries/domain/journal_entry.dart';

class EntryDetailScreen extends ConsumerWidget {
  final JournalEntry entry;

  const EntryDetailScreen({super.key, required this.entry});

  String _sentimentLabel(double score) {
    if (score >= 0.2) return 'Positive';
    if (score <= -0.2) return 'Negative';
    return 'Neutral';
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text('Remove this journal entry permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final authRepo = ref.read(authRepositoryProvider);
    final user =
        ref.read(authStateChangesProvider).valueOrNull ?? authRepo.currentUser;
    if (user == null) return;
    await ref.read(entryRepositoryProvider).deleteEntry(user.uid, entry.id);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formattedDate = DateFormat('EEEE, MMM d, yyyy • h:mm a')
        .format(entry.createdAt.toLocal());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entry Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Entry',
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              formattedDate,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  label: Text(
                    '${entry.mood} / 5 - ${JournalEntry.moodLabel(entry.mood)}',
                  ),
                ),
                Chip(
                  label: Text(
                    'Sentiment: ${_sentimentLabel(entry.baselineSentiment)} (${entry.baselineSentiment.toStringAsFixed(2)})',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Reflection',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    entry.text.isEmpty ? 'No reflection written.' : entry.text,
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
