import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/path.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';

Future<T> decodeJSONTask<T>(String data) async {
  return compute<String, T>(_decodeJSON, data);
}

Future<T> _decodeJSON<T>(String content) async {
  return json.decode(content);
}

/// Throws [FormatException] when the file is not UTF-8.
Future<String?> readTextFileTask(String path) {
  return compute(_readTextFile, path);
}

String? _readTextFile(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return null;
  }
  return utf8.decode(file.readAsBytesSync());
}

typedef ConfigCounts = ({int groups, int proxies, int rules, int ruleSets});

const _singBoxGroupTypes = {'selector', 'urltest'};

const _plainOutboundTypes = {'direct', 'block', 'dns'};

/// Counts a sing-box config: groups are selector and urltest outbounds,
/// proxies the other outbounds but direct, block and dns, plus endpoints.
ConfigCounts configCountsOf(Map<Object?, Object?> config) {
  var groups = 0;
  var proxies = 0;
  for (final key in const ['outbounds', 'endpoints']) {
    final entries = config[key];
    if (entries is! List) {
      continue;
    }
    for (final entry in entries) {
      final type = entry is Map ? entry['type'] : null;
      if (_singBoxGroupTypes.contains(type)) {
        groups++;
      } else if (type is String && !_plainOutboundTypes.contains(type)) {
        proxies++;
      }
    }
  }
  final route = config['route'];
  int lengthOf(String key) =>
      route is Map && route[key] is List ? (route[key] as List).length : 0;
  return (
    groups: groups,
    proxies: proxies,
    rules: lengthOf('rules'),
    ruleSets: lengthOf('rule_set'),
  );
}

typedef ShakingStoreArgs = ({
  Iterable<int> profileIds,
  Iterable<int> scriptIds,
});

Future<List<String>> shakingProfileTask(ShakingStoreArgs data) async {
  return compute<
    ({ShakingStoreArgs args, RootIsolateToken token}),
    List<String>
  >(_shakingProfileTask, (args: data, token: RootIsolateToken.instance!));
}

Future<List<String>> _shakingProfileTask(
  ({ShakingStoreArgs args, RootIsolateToken token}) data,
) async {
  BackgroundIsolateBinaryMessenger.ensureInitialized(data.token);
  return shakeOrphanFiles(
    profileIds: data.args.profileIds,
    scriptIds: data.args.scriptIds,
    profilesDirPath: await appPath.profilesPath,
    scriptsDirPath: await appPath.scriptsDirPath,
  );
}

@visibleForTesting
List<String> shakeOrphanFiles({
  required Iterable<int> profileIds,
  required Iterable<int> scriptIds,
  required String profilesDirPath,
  required String scriptsDirPath,
}) {
  final List<String> targets = [];
  void scanDirectory(Directory dir, bool Function(String baseName) isLive) {
    if (!dir.existsSync()) return;
    final entities = dir.listSync(recursive: false, followLinks: false);

    for (final entity in entities) {
      if (entity is! File) {
        continue;
      }
      if (!isLive(basename(entity.path))) {
        targets.add(entity.path);
      }
    }
  }

  // `<id>.json`, `<id>.override.json` and `<id>.extend.json` belong to `<id>`.
  bool Function(String) isLiveId(Iterable<int> ids) =>
      (name) => ids.contains(int.tryParse(name.split('.').first));

  scanDirectory(Directory(profilesDirPath), isLiveId(profileIds));
  scanDirectory(Directory(scriptsDirPath), isLiveId(scriptIds));
  return targets;
}

Future<String> encodeLogsTask(List<Log> data) async {
  return compute<List<Log>, String>(_encodeLogsTask, data);
}

Future<String> _encodeLogsTask(List<Log> data) async {
  final logsRaw = data.map((item) => item.toString());
  final logsRawString = logsRaw.join('\n');
  return logsRawString;
}
