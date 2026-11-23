import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../entries/domain/journal_entry.dart';

class EntryDetailScreen extends StatelessWidget {
  final JournalEntry entry;

  const EntryDetailScreen({super.key, required this.entry});

  String _sentimentLabel(double score) {
    if (score >= 0.2) return 'Positive';
    if (score <= -0.2) return 'Negative';
    return 'Neutral';
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('EEEE, MMM d, yyyy • h:mm a')
        .format(entry.createdAt.toLocal());

    return Scaffold(
      appBar: AppBar(title: const Text('Entry Detail')),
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
