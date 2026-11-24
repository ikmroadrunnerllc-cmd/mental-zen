import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/settings/data/remote_config_service.dart';

class FakeRemoteConfigBackend implements RemoteConfigBackend {
  Map<String, dynamic> values = {};
  bool shouldThrow = false;

  @override
  Future<Map<String, dynamic>> fetchValues() async {
    if (shouldThrow) {
      throw Exception('Network timeout');
    }
    return values;
  }
}

void main() {
  group('RemoteConfigService', () {
    test('loads valid fetched parameters', () async {
      final backend = FakeRemoteConfigBackend()
        ..values = {
          'ai_insight_enabled': false,
          'max_entry_characters': 800,
          'prompt_version': '1.1.0',
        };
      final service = RemoteConfigService(backend: backend);

      final config = await service.loadConfig();

      expect(config.aiInsightEnabled, isFalse);
      expect(config.maxEntryCharacters, 800);
      expect(config.promptVersion, '1.1.0');
    });

    test('falls back to defaults for invalid types or values', () async {
      final backend = FakeRemoteConfigBackend()
        ..values = {
          'ai_insight_enabled': 'not_a_bool',
          'max_entry_characters': -5,
          'prompt_version': 123,
        };
      final service = RemoteConfigService(backend: backend);

      final config = await service.loadConfig();

      expect(config.aiInsightEnabled, isTrue);
      expect(config.maxEntryCharacters, 1000);
      expect(config.promptVersion, '1.0.0');
    });

    test('continues with static defaults on fetch failure', () async {
      final backend = FakeRemoteConfigBackend()..shouldThrow = true;
      final service = RemoteConfigService(backend: backend);

      final config = await service.loadConfig();

      expect(config.aiInsightEnabled, isTrue);
      expect(config.maxEntryCharacters, 1000);
    });
  });
}
