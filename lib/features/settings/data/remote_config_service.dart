import 'package:firebase_remote_config/firebase_remote_config.dart';

class RemoteAppConfig {
  final bool aiInsightEnabled;
  final int maxEntryCharacters;
  final String promptVersion;

  const RemoteAppConfig({
    this.aiInsightEnabled = true,
    this.maxEntryCharacters = 1000,
    this.promptVersion = '1.0.0',
  });
}

abstract class RemoteConfigBackend {
  Future<Map<String, dynamic>> fetchValues();
}

class FirebaseRemoteConfigBackend implements RemoteConfigBackend {
  final FirebaseRemoteConfig? remoteConfig;

  FirebaseRemoteConfigBackend({this.remoteConfig});

  @override
  Future<Map<String, dynamic>> fetchValues() async {
    final rc = remoteConfig ?? FirebaseRemoteConfig.instance;
    await rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 5),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );
    await rc.setDefaults({
      'ai_insight_enabled': true,
      'max_entry_characters': 1000,
      'prompt_version': '1.0.0',
    });
    await rc.fetchAndActivate();
    return {
      'ai_insight_enabled': rc.getBool('ai_insight_enabled'),
      'max_entry_characters': rc.getInt('max_entry_characters'),
      'prompt_version': rc.getString('prompt_version'),
    };
  }
}

class RemoteConfigService {
  final RemoteConfigBackend _backend;

  RemoteConfigService({RemoteConfigBackend? backend})
    : _backend = backend ?? FirebaseRemoteConfigBackend();

  Future<RemoteAppConfig> loadConfig() async {
    try {
      final raw = await _backend.fetchValues();
      final aiEnabled = raw['ai_insight_enabled'] is bool
          ? raw['ai_insight_enabled'] as bool
          : true;
      final rawMax = raw['max_entry_characters'];
      final maxChars = rawMax is int && rawMax >= 100 && rawMax <= 5000
          ? rawMax
          : 1000;
      final rawVersion = raw['prompt_version'];
      final promptVersion = rawVersion is String && rawVersion.trim().isNotEmpty
          ? rawVersion.trim()
          : '1.0.0';

      return RemoteAppConfig(
        aiInsightEnabled: aiEnabled,
        maxEntryCharacters: maxChars,
        promptVersion: promptVersion,
      );
    } catch (_) {
      return const RemoteAppConfig();
    }
  }
}
