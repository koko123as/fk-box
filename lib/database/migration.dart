import 'package:mew_box/common/common.dart';
import 'package:mew_box/models/models.dart';

interface class MigrationStore {
  const MigrationStore();

  /// False when the backing store could not be opened at all, as opposed to a
  /// store that opened but holds nothing.
  Future<bool> get isAvailable => preferences.isInit;

  Future<Map<String, Object?>?> getConfigMap() => preferences.getConfigMap();

  Future<int> getVersion() => preferences.getVersion();

  Future<bool> saveConfig(Config config) => preferences.saveConfig(config);

  Future<void> setVersion(int version) => preferences.setVersion(version);
}

/// Reads the stored settings and stamps the data version. MewBox carries no
/// data from older apps, so nothing is converted.
class Migration {
  final MigrationStore _store;

  Migration({required MigrationStore store}) : _store = store;

  /// The data version backups carry; an app refuses one newer than its own.
  static const currentVersion = 1;

  Future<Config> run() async {
    final version = await _store.getVersion();
    if (version > currentVersion) {
      throw StateError(
        'Local data version $version is newer than $currentVersion.',
      );
    }
    final config = Config.realFromJson(await _store.getConfigMap());
    if (version == currentVersion) {
      return config;
    }
    if (!await _store.saveConfig(config)) {
      // An unopenable store is reported later by the corrupt-cache dialog,
      // which offers a reset; failing here would hide that path.
      if (await _store.isAvailable) {
        throw StateError('Failed to save preferences');
      }
      return config;
    }
    await _store.setVersion(currentVersion);
    return config;
  }
}

final migration = Migration(store: const MigrationStore());
