import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../entries/domain/entry_controller.dart';
import '../domain/insight_controller.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insightsAsync = ref.watch(insightsStreamProvider);
    final entries = ref.watch(entriesStreamProvider).valueOrNull ?? const [];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              AppStrings.insightsTab,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            insightsAsync.when(
              data: (insights) {
                if (insights.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 40,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No daily insight yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Save a journal entry on the Today tab to generate a reflection.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final latest = insights.first;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Daily Insight • ${latest.dateKey}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    latest.isFallback ||
                                            latest.confidence == 'low'
                                        ? 'Low Confidence'
                                        : '${latest.confidence.toUpperCase()} Confidence',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              latest.insight,
                              style: const TextStyle(fontSize: 15, height: 1.4),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Sentiment Score: ${latest.sentiment.toStringAsFixed(2)} (Baseline: ${latest.baselineSentiment.toStringAsFixed(2)})',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: latest.topics
                                  .map((t) => Chip(label: Text('#$t')))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Recent 14-Day Trend (${entries.length} entries)',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...insights.take(14).map((item) {
                      return ListTile(
                        dense: true,
                        title: Text(item.dateKey),
                        subtitle: Text(
                          item.insight,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(item.sentiment.toStringAsFixed(2)),
                      );
                    }),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Text('Could not load insights: $err'),
            ),
          ],
        ),
      ),
    );
  }
}
