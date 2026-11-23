import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../domain/entry_controller.dart';
import '../domain/journal_entry.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final _textController = TextEditingController();
  int? _selectedMood;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      setState(() {
        _charCount = _textController.text.length;
      });
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final moodError = EntryValidation.validateMood(_selectedMood);
    if (moodError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(moodError)));
      return;
    }

    final textError = EntryValidation.validateText(_textController.text);
    if (textError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(textError)));
      return;
    }

    final saved = await ref
        .read(entryControllerProvider.notifier)
        .submitEntry(mood: _selectedMood, text: _textController.text);

    if (!mounted) return;
    if (saved != null) {
      setState(() {
        _selectedMood = null;
        _textController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved.isPendingSync
                ? AppStrings.offlineSaved
                : AppStrings.entrySaved,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitState = ref.watch(entryControllerProvider);
    final entriesAsync = ref.watch(entriesStreamProvider);
    final streak = ref.watch(currentStreakProvider);
    final todayDate = DateFormat('EEEE, MMM d').format(DateTime.now());
    final todayKey = JournalEntry.formatDateKey(DateTime.now());

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.todayTab,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        todayDate,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label:
                      'Current streak: ${streak == 1 ? '1 day' : '$streak days'}',
                  child: Chip(
                    label: Text(streak == 1 ? '1 Day' : '$streak Days'),
                    backgroundColor: Colors.grey.shade200,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              AppStrings.howAreYouFeeling,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: List.generate(5, (index) {
                final score = index + 1;
                final selected = _selectedMood == score;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: index < 4 ? 6 : 0),
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _selectedMood = score;
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: selected
                              ? Colors.black87
                              : Colors.white,
                          foregroundColor: selected
                              ? Colors.white
                              : Colors.black87,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          '$score',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            if (_selectedMood != null) ...[
              const SizedBox(height: 6),
              Text(
                'Selected: $_selectedMood - ${JournalEntry.moodLabel(_selectedMood!)}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
            const SizedBox(height: 20),
            const Text(
              AppStrings.dailyReflection,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _textController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: AppStrings.reflectionHint,
                border: const OutlineInputBorder(),
                errorText: EntryValidation.validateText(_textController.text),
                counterText: '$_charCount / ${EntryValidation.maxCharacters}',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: submitState.isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: submitState.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        AppStrings.saveEntry,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.reflectionPromptTitle,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 6),
                  Text(
                    AppStrings.reflectionPromptBody,
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            entriesAsync.when(
              data: (entries) {
                final todayEntries = entries
                    .where((e) => e.dateKey == todayKey)
                    .toList();
                if (todayEntries.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Today's Entries",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...todayEntries.map((entry) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            'Mood: ${entry.mood}/5 (${JournalEntry.moodLabel(entry.mood)})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            entry.text.isEmpty
                                ? 'No reflection text'
                                : entry.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: entry.isPendingSync
                              ? const Chip(label: Text(AppStrings.offlineSaved))
                              : null,
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Text('Could not load entries: $err'),
            ),
          ],
        ),
      ),
    );
  }
}
