import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

typedef SetuidCommandRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

/// tsnet writes a tailscale endpoint's state as root, past sing-box's chown.
const _setuidTailscaleStateDirectory = 'tailscale-elevated';

const _sharedStateNames = ['cache.db', 'tailscale'];

String withSetuidState(String config) {
  final Object? value;
  try {
    value = jsonDecode(config);
  } on FormatException {
    return config;
  }
  if (value is! Map<String, Object?>) return config;
  final endpoints = value['endpoints'];
  if (endpoints is! List) return config;
  var changed = false;
  final placed = <Object?>[];
  for (final endpoint in endpoints) {
    if (endpoint is Map<String, Object?> &&
        endpoint['type'] == 'tailscale' &&
        (endpoint['state_directory'] ?? '') == '') {
      changed = true;
      placed.add({
        ...endpoint,
        'state_directory': _setuidTailscaleStateDirectory,
      });
    } else {
      placed.add(endpoint);
    }
  }
  if (!changed) return config;
  return jsonEncode({...value, 'endpoints': placed});
}

/// sing-box chowns what it creates to `SUDO_UID`/`SUDO_GID` when they are set.
Future<Map<String, String>?> setuidOwnerEnvironment(
  SetuidCommandRunner run,
) async {
  final uid = await _id(run, '-u');
  final gid = await _id(run, '-g');
  if (uid == null || gid == null || uid == 0) return null;
  return {'SUDO_UID': '$uid', 'SUDO_GID': '$gid'};
}

/// An ordinary run starts fresh beside state root left, not failing on it.
Future<List<String>> setAsideForeignState(
  String directory,
  SetuidCommandRunner run, {
  required bool isMacOS,
  DateTime Function() now = DateTime.now,
}) async {
  final uid = await _id(run, '-u');
  if (uid == null) return const [];
  final moved = <String>[];
  for (final name in _sharedStateNames) {
    final path = p.join(directory, name);
    if (FileSystemEntity.typeSync(path, followLinks: false) ==
        FileSystemEntityType.notFound) {
      continue;
    }
    final owner = await _owner(run, path, isMacOS: isMacOS);
    if (owner == null || owner == uid) continue;
    final aside = '$path.root-${now().millisecondsSinceEpoch}';
    try {
      await (FileSystemEntity.isDirectorySync(path)
          ? Directory(path).rename(aside)
          : File(path).rename(aside));
      moved.add(aside);
    } on FileSystemException {
      continue;
    }
  }
  return moved;
}

Future<int?> _id(SetuidCommandRunner run, String flag) async {
  try {
    final result = await run('id', [flag]);
    if (result.exitCode != 0) return null;
    return int.tryParse(result.stdout.toString().trim());
  } on ProcessException {
    return null;
  }
}

Future<int?> _owner(
  SetuidCommandRunner run,
  String path, {
  required bool isMacOS,
}) async {
  try {
    final result = await run(
      'stat',
      isMacOS ? ['-f', '%u', path] : ['-c', '%u', path],
    );
    if (result.exitCode != 0) return null;
    return int.tryParse(result.stdout.toString().trim());
  } on ProcessException {
    return null;
  }
}
