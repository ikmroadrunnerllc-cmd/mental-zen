import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/account_service.dart';
import '../data/analytics_service.dart';
import '../data/remote_config_service.dart';
import '../domain/reminder_service.dart';

final aiInsightUserToggleProvider = StateProvider<bool>((ref) => true);

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService();
});

final accountServiceProvider = Provider<AccountService>((ref) {
  return AccountService();
});

final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  return RemoteConfigService();
});

final remoteConfigProvider = FutureProvider<RemoteAppConfig>((ref) {
  return ref.watch(remoteConfigServiceProvider).loadConfig();
});

final effectiveAiEnabledProvider = Provider<bool>((ref) {
  final userToggle = ref.watch(aiInsightUserToggleProvider);
  final remote =
      ref.watch(remoteConfigProvider).valueOrNull ?? const RemoteAppConfig();
  return userToggle && remote.aiInsightEnabled;
});

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService();
});
