import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../auth/domain/auth_state.dart';
import '../../entries/domain/entry_controller.dart';
import '../data/account_service.dart';
import '../domain/settings_controller.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _reminderEnabled = false;
  String _reminderTime = '20:00';
  bool _busy = false;

  Future<void> _toggleReminder(bool value) async {
    final service = ref.read(reminderServiceProvider);
    if (!value) {
      await service.disableDailyReminder();
      if (!mounted) return;
      setState(() => _reminderEnabled = false);
      return;
    }

    final result = await service.enableDailyReminder(_reminderTime);
    if (!mounted) return;
    setState(() {
      _reminderEnabled = result.enabled;
      _reminderTime = result.time;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _pickReminderTime() async {
    final parts = _reminderTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 20,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _reminderTime = formatted);
    if (_reminderEnabled) {
      await _toggleReminder(true);
    }
  }

  Future<void> _exportData() async {
    final entries = ref.read(entriesStreamProvider).valueOrNull ?? const [];
    final jsonStr = AccountService.buildExportJson(entries);
    String savedPath = '';
    try {
      final file = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}mental_zen_export.json',
      );
      await file.writeAsString(jsonStr);
      savedPath = file.path;
    } catch (_) {}

    await ref
        .read(analyticsServiceProvider)
        .logDataExported(entryCount: entries.length);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Journal Data'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (savedPath.isNotEmpty) ...[
                Text('Saved to: $savedPath'),
                const SizedBox(height: 8),
              ],
              SelectableText(jsonStr, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonStr));
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Copy JSON'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount() async {
    final authRepo = ref.read(authRepositoryProvider);
    final user =
        ref.read(authStateChangesProvider).valueOrNull ?? authRepo.currentUser;
    if (user == null) return;

    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes all journal entries, insights, and your account. Type DELETE to confirm.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'DELETE',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    // Not disposed here: the dialog still uses it while its closing
    // animation plays. It is freed once the dialog is gone.
    final typed = controller.text.trim();
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final ok = await ref
          .read(accountServiceProvider)
          .deleteAccount(uid: user.uid, confirmationText: typed);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Type DELETE in all caps to confirm.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Account deletion failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = ref.watch(authRepositoryProvider);
    final user =
        ref.watch(authStateChangesProvider).valueOrNull ?? authRepo.currentUser;
    final aiEnabled = ref.watch(aiInsightUserToggleProvider);
    final remoteConfig = ref.watch(remoteConfigProvider).valueOrNull;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            AppStrings.settingsTab,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            user?.email ?? 'Signed in',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            title: const Text('AI Daily Insights'),
            subtitle: const Text(
              'Uses server-side Gemini with PII stripping and 4s offline fallback',
            ),
            value: aiEnabled,
            onChanged: (v) {
              ref.read(aiInsightUserToggleProvider.notifier).state = v;
            },
          ),
          SwitchListTile(
            title: const Text('Daily Journal Reminder'),
            subtitle: Text('Scheduled time: $_reminderTime'),
            value: _reminderEnabled,
            onChanged: _toggleReminder,
          ),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Reminder Time'),
            subtitle: Text(_reminderTime),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickReminderTime,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Export Journal Data (JSON)'),
            onTap: _exportData,
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign Out'),
            onTap: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text(
              'Delete Account',
              style: TextStyle(color: Colors.red),
            ),
            onTap: _busy ? null : _deleteAccount,
          ),
          if (remoteConfig != null) ...[
            const SizedBox(height: 16),
            Text(
              'Prompt v${remoteConfig.promptVersion} • Max ${remoteConfig.maxEntryCharacters} chars',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }
}
