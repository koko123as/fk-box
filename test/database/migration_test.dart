import 'dart:convert';

import 'package:mew_box/database/migration.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Migration', () {
    test('reads the stored config without rewriting it', () async {
      final configMap = _configMap();
      final store = _FakeMigrationStore(
        configMap: configMap,
        version: Migration.currentVersion,
      );

      final config = await Migration(store: store).run();

      expect(config, Config.realFromJson(configMap));
      expect(store.events, ['getVersion', 'getConfigMap']);
    });

    test('a first start saves the config and stamps the version', () async {
      final store = _FakeMigrationStore(configMap: null, version: 0);

      final config = await Migration(store: store).run();

      expect(store.savedConfig, config);
      expect(store.version, Migration.currentVersion);
      expect(store.events, [
        'getVersion',
        'getConfigMap',
        'saveConfig',
        'setVersion',
      ]);
    });

    test('refuses data from a newer app', () async {
      final store = _FakeMigrationStore(
        configMap: _configMap(),
        version: Migration.currentVersion + 1,
      );

      await expectLater(Migration(store: store).run(), throwsStateError);
      expect(store.events, ['getVersion']);
    });

    test('fails when an open store cannot save', () async {
      final store = _FakeMigrationStore(
        configMap: null,
        version: 0,
        configSaveResult: false,
      );

      await expectLater(Migration(store: store).run(), throwsStateError);
      expect(store.version, 0);
    });

    test('leaves an unopenable store to the corrupt-cache dialog', () async {
      final store = _FakeMigrationStore(
        configMap: null,
        version: 0,
        configSaveResult: false,
        available: false,
      );

      final config = await Migration(store: store).run();

      expect(store.savedConfig, config);
      expect(store.version, 0);
      expect(store.events, [
        'getVersion',
        'getConfigMap',
        'saveConfig',
        'isAvailable',
      ]);
    });
  });
}

Map<String, Object?> _configMap() =>
    jsonDecode(jsonEncode(Config.realFromJson(null))) as Map<String, Object?>;

class _FakeMigrationStore implements MigrationStore {
  final Map<String, Object?>? configMap;
  final bool configSaveResult;
  final bool available;
  final List<String> events = [];

  int version;
  Config? savedConfig;

  _FakeMigrationStore({
    required this.configMap,
    required this.version,
    this.configSaveResult = true,
    this.available = true,
  });

  @override
  Future<bool> get isAvailable async {
    events.add('isAvailable');
    return available;
  }

  @override
  Future<Map<String, Object?>?> getConfigMap() async {
    events.add('getConfigMap');
    return configMap;
  }

  @override
  Future<int> getVersion() async {
    events.add('getVersion');
    return version;
  }

  @override
  Future<bool> saveConfig(Config config) async {
    events.add('saveConfig');
    savedConfig = config;
    return configSaveResult;
  }

  @override
  Future<void> setVersion(int version) async {
    events.add('setVersion');
    this.version = version;
  }
}
