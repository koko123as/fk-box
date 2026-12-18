import 'dart:io';

import 'package:mew_box/common/exception.dart';
import 'package:path/path.dart' as p;

/// The Helper's `policy.rs` for a sing-box the Helper does not start: the
/// rules sing-box's own daemon holds an elevated Core to (`experimental/boxdd`,
/// Insecure Mode off). Keep the two in step.
const elevatedPathKeys = {
  'cache_path',
  'certificate_directory_path',
  'certificate_path',
  'client_certificate_path',
  'client_key_path',
  'config_path',
  'credential_path',
  'data_directory',
  'external_ui',
  'initial_path',
  'key_path',
  'mesh_psk_file',
  'private_key_path',
  'state_directory',
  'taildrop_directory',
  'usages_path',
};

const _openConnectWrappers = ['csd', 'hip', 'tncc'];

/// Null when an elevated sing-box may run [config] in [root].
SingBoxException? elevatedConfigViolation(
  Map<String, Object?> config,
  String root, {
  Map<String, String>? environment,
}) {
  final feature = _insecureFeature(config);
  if (feature != null) {
    return SingBoxException(SingBoxError.insecureFeature, feature);
  }
  final env = environment ?? Platform.environment;
  final paths = [..._keyedPaths(config), ..._placedPaths(config)];
  for (final path in paths) {
    if (!_holds(root, path, env)) {
      return SingBoxException(SingBoxError.externalPath, path);
    }
  }
  return null;
}

String? _insecureFeature(Map<String, Object?> config) {
  final ntp = _map(config['ntp']);
  if (ntp['enabled'] == true && ntp['write_to_system'] == true) {
    return 'NTP `write_to_system`';
  }
  if (_typed(config['outbounds'], 'tor').isNotEmpty) return 'Tor outbound';
  if (_typed(
    config['endpoints'],
    'tailscale',
  ).any((endpoint) => _map(endpoint['ssh_server'])['enabled'] == true)) {
    return 'Tailscale `ssh_server`';
  }
  return _wrapper(config);
}

String? _wrapper(Object? value) {
  if (value is Map) {
    for (final name in _openConnectWrappers) {
      final path = _map(value[name])['wrapper_path'];
      if (path is String && path.isNotEmpty) {
        return 'OpenConnect `$name.wrapper_path`';
      }
    }
    for (final child in value.values) {
      final found = _wrapper(child);
      if (found != null) return found;
    }
  } else if (value is List) {
    for (final child in value) {
      final found = _wrapper(child);
      if (found != null) return found;
    }
  }
  return null;
}

Map<Object?, Object?> _map(Object? value) => value is Map ? value : const {};

List<Map<Object?, Object?>> _typed(Object? list, String type) => [
  if (list is List)
    for (final item in list)
      if (item is Map && item['type'] == type) item,
];

Iterable<String> _keyedPaths(Object? value) sync* {
  if (value is Map) {
    for (final MapEntry(:key, value: child) in value.entries) {
      if (elevatedPathKeys.contains(key)) {
        yield* _strings(child);
      } else {
        yield* _keyedPaths(child);
      }
    }
  } else if (value is List) {
    for (final child in value) {
      yield* _keyedPaths(child);
    }
  }
}

Iterable<String> _placedPaths(Map<String, Object?> config) sync* {
  final output = _map(config['log'])['output'];
  if (output != 'stderr' && output != 'stdout') yield* _strings(output);
  yield* _strings(_map(_map(config['experimental'])['cache_file'])['path']);
  final route = _map(config['route']);
  final ruleSets = route['rule_set'];
  if (ruleSets is List) {
    for (final ruleSet in ruleSets) {
      yield* _strings(_map(ruleSet)['path']);
    }
  }
  yield* _strings(_map(route['geoip'])['path']);
  yield* _strings(_map(route['geosite'])['path']);
  for (final hosts in _typed(_map(config['dns'])['servers'], 'hosts')) {
    yield* _strings(hosts['path']);
  }
  final services = config['services'];
  if (services is List) {
    for (final service in services) {
      yield* _strings(_map(_map(service)['dashboard'])['path']);
    }
  }
  final inbounds = config['inbounds'];
  if (inbounds is List) {
    for (final inbound in inbounds) {
      final masquerade = _map(inbound)['masquerade'];
      if (masquerade is String && masquerade.startsWith('file://')) {
        yield masquerade.substring('file://'.length);
      } else if (_map(masquerade)['type'] == 'file') {
        yield* _strings(_map(masquerade)['directory']);
      }
    }
  }
}

Iterable<String> _strings(Object? value) sync* {
  if (value is String && value.isNotEmpty) {
    yield value;
  } else if (value is List) {
    for (final item in value) {
      yield* _strings(item);
    }
  }
}

bool _holds(String root, String path, Map<String, String> env) {
  return [
    path,
    if (path.contains(r'$')) expandEnvironment(path, env),
  ].every((written) => _holdsOne(root, written));
}

bool _holdsOne(String root, String written) {
  final lexicalRoot = p.normalize(p.absolute(root));
  final path = p.normalize(p.join(lexicalRoot, written));
  if (!_within(path, lexicalRoot)) return false;
  final String resolvedRoot;
  try {
    resolvedRoot = Directory(lexicalRoot).resolveSymbolicLinksSync();
  } on FileSystemException {
    return false;
  }
  var existing = path;
  while (FileSystemEntity.typeSync(existing, followLinks: false) ==
      FileSystemEntityType.notFound) {
    final parent = p.dirname(existing);
    if (parent == existing) return false;
    existing = parent;
  }
  final String resolved;
  try {
    resolved = Link(existing).resolveSymbolicLinksSync();
  } on FileSystemException {
    return false;
  }
  final rest = p.relative(path, from: existing);
  return _within(p.normalize(p.join(resolved, rest)), resolvedRoot);
}

bool _within(String path, String root) =>
    p.equals(path, root) || p.isWithin(root, path);

/// Go's `os.ExpandEnv`: `$NAME` and `${NAME}`, an unset name expanding to
/// nothing.
String expandEnvironment(String text, Map<String, String> env) {
  return text.replaceAllMapped(
    RegExp(r'\$(?:\{([^}]*)\}|([A-Za-z0-9_]+))'),
    (match) => env[match.group(1) ?? match.group(2)] ?? '',
  );
}
