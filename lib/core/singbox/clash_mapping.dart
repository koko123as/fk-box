import 'dart:convert';

import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/enum/enum.dart';

import 'clash_api.dart';

/// sing-box's stand-in group for Clash dashboards. It lists the outbounds and
/// names the default one, but it is no outbound, so nothing selects it.
const singBoxGlobalGroup = 'GLOBAL';

/// The `icon` each selector or urltest outbound carries, by tag.
Map<String, String> iconsOf(Map<String, JsonMap> outbounds) => {
  for (final MapEntry(key: tag, value: outbound) in outbounds.entries)
    if (outbound case {'icon': final String icon} when icon.isNotEmpty)
      tag: icon,
};

/// The URL a urltest group tests with when its config names none.
const singBoxDefaultTestUrl = 'https://www.gstatic.com/generate_204';

/// The app's proxy or group type for the name the Clash API gives a sing-box
/// outbound type.
String proxyTypeOf(String clashType) => switch (clashType) {
  'Shadowsocks' => 'ss',
  'SOCKS' => 'socks5',
  'Selector' => 'select',
  'URLTest' => 'url-test',
  'Reject' || 'Block' => 'reject',
  'OpenVPN Client' => 'openvpn',
  _ => clashType.toLowerCase().replaceAll(' ', '-'),
};

/// The JSON sing-box runs as an object, empty when it is none.
JsonMap decodeSingBoxConfig(String json) {
  try {
    final value = jsonDecode(json);
    return value is Map ? clashObject(value) : const {};
  } on FormatException {
    return const {};
  }
}

/// The outbounds and endpoints of [config] by tag.
Map<String, JsonMap> outboundsOf(JsonMap config) => {
  for (final section in ['outbounds', 'endpoints'])
    if (config[section] case final List items)
      for (final item in items)
        if (item case {'tag': final String tag} when tag.isNotEmpty)
          tag: clashObject(item),
};

/// The port of the first mixed inbound of [config].
int? mixedPortOf(JsonMap config) {
  for (final inbound in config['inbounds'] as List? ?? const []) {
    if (inbound case {'type': 'mixed', 'listen_port': final int port}) {
      return port;
    }
  }
  return null;
}

/// Whether [config] takes proxy clients itself, which keeps the Android
/// service from adding a mixed inbound to a run without the VPN.
bool hasProxyInbound(JsonMap config) => [
  for (final inbound in config['inbounds'] as List? ?? const [])
    if (inbound is Map) inbound['type'],
].any(const {'mixed', 'http', 'socks'}.contains);

/// The `url` each urltest outbound tests with.
Map<String, String> testUrlsOf(Map<String, JsonMap> outbounds) => {
  for (final MapEntry(key: tag, value: outbound) in outbounds.entries)
    if (outbound['type'] == 'urltest')
      tag: outbound['url'] as String? ?? singBoxDefaultTestUrl,
};

/// The listing `GET /proxies` answers as the app's groups and nodes: a
/// selector is a select group and a urltest group a url-test one.
ProxyGroupsDto proxyGroupsOf(
  Map<String, JsonMap> proxies, {
  Map<String, String> testUrls = const {},
  Map<String, String> icons = const {},
}) {
  final groups = <GroupInfo>[];
  final nodes = <NodeInfo>[];
  for (final MapEntry(key: name, value: proxy) in proxies.entries) {
    if (name == singBoxGlobalGroup) continue;
    final type = proxyTypeOf(proxy['type'] as String? ?? '');
    final all = proxy['all'];
    if (all is! List) {
      nodes.add(NodeInfo(name: name, type: type));
      continue;
    }
    final now = proxy['now'] as String? ?? '';
    groups.add(
      GroupInfo(
        name: name,
        type: type,
        now: now.isEmpty ? null : now,
        all: [for (final member in all) member as String],
        testUrl: testUrls[name] ?? '',
        hidden: false,
        icon: icons[name] ?? '',
        emptyFallback: '',
      ),
    );
  }
  return ProxyGroupsDto(
    order: [for (final group in groups) group.name],
    groups: groups,
    nodes: nodes,
  );
}

String outboundTypeOf(String type) => switch (type) {
  'shadowsocks' => 'ss',
  'socks' => 'socks5',
  'selector' => 'select',
  'urltest' => 'url-test',
  'block' => 'reject',
  _ => type,
};

/// [proxyGroupsOf]'s listing read off a stopped config: a selector on the
/// [selection] pick, else its `default`, else its first member.
ProxyGroupsDto configProxyGroupsOf(
  Map<String, JsonMap> outbounds, {
  Map<String, String> selection = const {},
  Map<String, String> icons = const {},
}) {
  final groups = <GroupInfo>[];
  final nodes = <NodeInfo>[];
  for (final MapEntry(key: name, value: outbound) in outbounds.entries) {
    final type = outboundTypeOf(outbound['type'] as String? ?? '');
    final members = outbound['outbounds'];
    if (members is! List || (type != 'select' && type != 'url-test')) {
      nodes.add(NodeInfo(name: name, type: type));
      continue;
    }
    final all = [for (final member in members) '$member'];
    final pick = selection[name];
    final fallback = outbound['default'];
    final picked = all.contains(pick)
        ? pick
        : all.contains(fallback)
        ? fallback as String
        : all.firstOrNull;
    groups.add(
      GroupInfo(
        name: name,
        type: type,
        now: type == 'select' ? picked : null,
        all: all,
        testUrl: type == 'url-test'
            ? outbound['url'] as String? ?? singBoxDefaultTestUrl
            : '',
        hidden: false,
        icon: icons[name] ?? outbound['icon'] as String? ?? '',
        emptyFallback: '',
      ),
    );
  }
  return ProxyGroupsDto(
    order: [for (final group in groups) group.name],
    groups: groups,
    nodes: nodes,
  );
}

/// What each selector has picked, by group.
Map<String, String> selectionsOf(Map<String, JsonMap> proxies) => {
  for (final MapEntry(key: name, value: proxy) in proxies.entries)
    if (proxy['type'] == 'Selector')
      if (proxy['now'] case final String now when now.isNotEmpty) name: now,
};

/// Gives sing-box's connection UUIDs the int ids the app keys connections by.
final class ConnectionIds {
  var _next = 1;
  final _ids = <String, int>{};
  final _uuids = <int, String>{};

  int idOf(String uuid) => _ids.putIfAbsent(uuid, () {
    final id = _next++;
    _uuids[id] = uuid;
    return id;
  });

  String? uuidOf(int id) => _uuids[id];

  /// Forgets every connection [open] does not list.
  void retain(Set<String> open) {
    _ids.removeWhere((uuid, id) {
      if (open.contains(uuid)) return false;
      _uuids.remove(id);
      return true;
    });
  }
}

final _owner = RegExp(r'^(.*) \(([^()]*)\)$');

/// sing-box writes the owner as `path`, `path (user)`, `path (uid)` or a bare
/// uid, where path is a package name on Android.
({String? path, int? uid}) _ownerOf(String value) {
  if (value.isEmpty) return (path: null, uid: null);
  final match = _owner.firstMatch(value);
  if (match == null) {
    final uid = int.tryParse(value);
    return uid == null ? (path: value, uid: null) : (path: null, uid: uid);
  }
  return (path: match.group(1), uid: int.tryParse(match.group(2)!));
}

String _processOf(String path) => path.split(RegExp(r'[/\\]')).last;

/// The app a connection's owner names: its package on Android, its process
/// elsewhere, or empty when sing-box knows only a uid or nothing.
String usageAppOf(String processPath) {
  final path = _ownerOf(processPath).path;
  return path == null ? '' : _processOf(path);
}

String? _nonEmpty(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

int _port(Object? value) => switch (value) {
  final int port => port,
  final String port => int.tryParse(port) ?? 0,
  _ => 0,
};

ConnectionInfo connectionOf(JsonMap json, ConnectionIds ids) {
  final metadata = clashObject(json['metadata']);
  final inbound = (metadata['type'] as String? ?? '').split('/');
  final owner = _ownerOf(metadata['processPath'] as String? ?? '');
  final start = DateTime.tryParse(json['start'] as String? ?? '');
  return ConnectionInfo(
    id: ids.idOf(json['id'] as String),
    start: start?.millisecondsSinceEpoch ?? 0,
    network: metadata['network'] as String? ?? '',
    sourceIp: metadata['sourceIP'] as String? ?? '',
    sourcePort: _port(metadata['sourcePort']),
    destinationIp: _nonEmpty(metadata['destinationIP']),
    destinationPort: _port(metadata['destinationPort']),
    host: _nonEmpty(metadata['host']),
    inboundType: inbound.first,
    inboundName: inbound.length > 1 ? inbound.sublist(1).join('/') : null,
    dnsMode: _nonEmpty(metadata['dnsMode']),
    uid: owner.uid,
    process: owner.path == null ? null : _processOf(owner.path!),
    processPath: owner.path,
    chains: [for (final name in json['chains'] as List? ?? const []) '$name'],
    rule: json['rule'] as String? ?? '',
    rulePayload: json['rulePayload'] as String? ?? '',
    upload: json['upload'] as int? ?? 0,
    download: json['download'] as int? ?? 0,
  );
}

/// Turns the whole set sing-box sends every interval into the updates the app
/// reads: the first set whole, then what opened, closed and moved since.
final class ConnectionDiff {
  final ConnectionIds ids;
  final bool counters;
  Map<int, ConnectionInfo>? _last;

  ConnectionDiff(this.ids, {this.counters = true});

  /// Null when nothing changed since the last set.
  ConnectionUpdate? next(JsonMap snapshot) {
    final items = [
      for (final item in snapshot['connections'] as List? ?? const [])
        clashObject(item),
    ];
    final current = <int, ConnectionInfo>{};
    for (final item in items) {
      if (item['id'] is! String) continue;
      final info = connectionOf(item, ids);
      current[info.id] = info;
    }
    ids.retain({for (final item in items) '${item['id']}'});
    final last = _last;
    _last = current;
    if (last == null) {
      return ConnectionsReset(ConnectionSnapshot(current.values.toList()));
    }
    final opened = [
      for (final MapEntry(:key, :value) in current.entries)
        if (!last.containsKey(key)) value,
    ];
    final closed = [
      for (final id in last.keys)
        if (!current.containsKey(id)) id,
    ];
    final moved = <ConnectionCounter>[];
    for (final MapEntry(:key, :value) in current.entries) {
      final before = last[key];
      if (!counters || before == null) continue;
      if (before.upload == value.upload && before.download == value.download) {
        continue;
      }
      moved.add(
        ConnectionCounter(
          id: key,
          upload: value.upload,
          download: value.download,
        ),
      );
    }
    if (opened.isEmpty && closed.isEmpty && moved.isEmpty) return null;
    return ConnectionsChanged(
      ConnectionDelta(opened: opened, closed: closed, counters: moved),
    );
  }
}

/// The level the Clash API's `/logs` takes for the app's level.
String clashLogLevelOf(LogLevel level) => switch (level) {
  LogLevel.debug => 'debug',
  LogLevel.info => 'info',
  LogLevel.warning => 'warn',
  LogLevel.error || LogLevel.silent => 'error',
};

LogEntry logEntryOf(JsonMap json, {required int time}) => LogEntry(
  level: logLevelNameOf(json['type'] as String? ?? ''),
  time: time,
  text: json['payload'] as String? ?? '',
);

/// sing-box's level name as the app's.
String logLevelNameOf(String clashLevel) => switch (clashLevel) {
  'trace' || 'debug' => LogLevel.debug.name,
  'warn' || 'warning' => LogLevel.warning.name,
  'error' || 'fatal' || 'panic' => LogLevel.error.name,
  _ => LogLevel.info.name,
};

/// The mode of [modes], as the config's rules write it, that the app's [mode]
/// names; null when the config has none.
String? clashModeOf(String mode, List<String> modes) {
  for (final candidate in modes) {
    if (candidate.toLowerCase() == mode.toLowerCase()) return candidate;
  }
  return null;
}
