import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/task.dart';

import 'advanced.dart';
import 'tailscale.dart';

const singBoxTunTag = 'tun-in';
const singBoxMixedTag = 'mewbox-mixed-in';
const singBoxApiServiceTag = 'mewbox-api';

/// The TUN, mixed port and LAN access a desktop build adds inbounds for.
typedef SingBoxLocalInbounds = ({bool tun, int mixedPort, bool allowLan});

const singBoxOffloadChars = 65536;

const _clashKeys = {
  'proxies',
  'proxy-groups',
  'proxy-providers',
  'rule-providers',
};

final _shareLink = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://');

/// What the app adds to a profile before sing-box runs it.
final class SingBoxInjection {
  final int clashApiPort;
  final String clashApiSecret;
  final String logLevel;

  /// The one cache file every run shares, elevated or not, as sing-box keeps
  /// one in its working directory.
  final String? cacheFilePath;

  final SingBoxLocalInbounds Function()? localInbounds;

  /// Adds the TUN inbound Android's VpnService opens if the profile has none.
  final bool platformTun;
  final List<String> includePackages;
  final List<String> excludePackages;

  /// Has sing-box find each connection's app, which traffic statistics count
  /// by, unless the profile sets `route.find_process` itself.
  final bool Function()? findProcess;

  /// The loopback port of the `api` service a desktop run gets for its
  /// tailscale endpoints, which the Clash API does not report.
  final int? apiServicePort;

  /// FlClash's TUN `dns-hijack: [any:53]`, see `.agents/architecture.md`.
  final bool Function()? hijackDns;

  const SingBoxInjection({
    required this.clashApiPort,
    required this.clashApiSecret,
    this.logLevel = 'info',
    this.cacheFilePath,
    this.localInbounds,
    this.platformTun = false,
    this.includePackages = const [],
    this.excludePackages = const [],
    this.findProcess,
    this.apiServicePort,
    this.hijackDns,
  });

  SingBoxInjection withClashApiOf(SingBoxConfig config) {
    final port = config.clashApiController.split(':').last;
    return SingBoxInjection(
      clashApiPort: int.tryParse(port) ?? clashApiPort,
      clashApiSecret: config.clashApiSecret,
      logLevel: logLevel,
      cacheFilePath: cacheFilePath,
      localInbounds: localInbounds,
      platformTun: platformTun,
      includePackages: includePackages,
      excludePackages: excludePackages,
      findProcess: findProcess,
      apiServicePort: config.apiServicePort ?? apiServicePort,
      hijackDns: hijackDns,
    );
  }

  /// What the callbacks read now, sendable to an isolate.
  SingBoxInjection settled() {
    final local = localInbounds?.call();
    final find = findProcess?.call() ?? false;
    final hijack = hijackDns?.call() ?? false;
    return SingBoxInjection(
      clashApiPort: clashApiPort,
      clashApiSecret: clashApiSecret,
      logLevel: logLevel,
      cacheFilePath: cacheFilePath,
      localInbounds: local == null ? null : () => local,
      platformTun: platformTun,
      includePackages: includePackages,
      excludePackages: excludePackages,
      findProcess: () => find,
      apiServicePort: apiServicePort,
      hijackDns: () => hijack,
    );
  }
}

final class SingBoxConfig {
  final String json;
  final String clashApiController;
  final String clashApiSecret;

  /// The `clash_mode` values route and DNS rules match, as written.
  final List<String> clashModes;

  /// The tags of the config's tailscale endpoints.
  final List<String> tailscaleEndpoints;

  /// The `icon` each selector or urltest outbound carries for the app's
  /// group listing, by tag; sing-box itself rejects the field.
  final Map<String, String> groupIcons;

  /// The loopback `api` service, which answers the Clash API secret.
  final String? apiServiceController;

  const SingBoxConfig({
    required this.json,
    required this.clashApiController,
    required this.clashApiSecret,
    required this.clashModes,
    this.tailscaleEndpoints = const [],
    this.apiServiceController,
    this.groupIcons = const {},
  });

  int? get apiServicePort => switch (apiServiceController) {
    final String controller => int.tryParse(controller.split(':').last),
    null => null,
  };

  bool get hasModeSwitch => clashModes.length > 1;

  /// The same config with its Clash API and `api` service answering only
  /// [secret].
  SingBoxConfig withSecret(String secret) => SingBoxConfig(
    json: json.replaceAll(
      '"secret": ${jsonEncode(clashApiSecret)}',
      '"secret": ${jsonEncode(secret)}',
    ),
    clashApiController: clashApiController,
    clashApiSecret: secret,
    clashModes: clashModes,
    tailscaleEndpoints: tailscaleEndpoints,
    apiServiceController: apiServiceController,
    groupIcons: groupIcons,
  );
}

Map<String, Object?> parseSingBoxProfile(String source) {
  final text = source.trim();
  if (text.isEmpty) {
    throw const ProfileConfigException(ProfileConfigError.empty);
  }
  if (_shareLink.hasMatch(text)) {
    throw const ProfileConfigException(ProfileConfigError.shareLink);
  }
  final Object? value;
  try {
    value = jsonDecode(text);
  } on FormatException catch (error) {
    throw ProfileConfigException(ProfileConfigError.notJson, error.message);
  }
  if (value is! Map<String, Object?>) {
    throw const ProfileConfigException(ProfileConfigError.notObject);
  }
  if (value.keys.any(_clashKeys.contains)) {
    throw const ProfileConfigException(ProfileConfigError.clash);
  }
  return value;
}

/// The `icon` of each selector or urltest outbound, by tag.
Map<String, String> singBoxGroupIconsOf(Map<String, Object?> config) => {
  for (final section in ['outbounds', 'endpoints'])
    if (config[section] case final List items)
      for (final item in items)
        if (item
            case {
              'type': 'selector' || 'urltest',
              'tag': final String tag,
              'icon': final String icon,
            }
            when tag.isNotEmpty && icon.isNotEmpty)
          tag: icon,
};

/// [singBoxGroupIconsOf], with every outbound and endpoint `icon` removed:
/// sing-box rejects the field as unknown, so what it runs carries none.
Map<String, String> takeSingBoxGroupIcons(Map<String, Object?> config) {
  final icons = singBoxGroupIconsOf(config);
  for (final section in ['outbounds', 'endpoints']) {
    if (config[section] case final List items) {
      for (final item in items) {
        if (item is Map) item.remove('icon');
      }
    }
  }
  return icons;
}

/// Objects merge key by key; anything else, arrays included, replaces what is
/// there, and a `null` in [override] removes the key, also inside an object
/// the base did not have.
Map<String, Object?> mergeSingBoxJson(
  Map<String, Object?> base,
  Map<String, Object?> override,
) {
  final merged = <String, Object?>{...base};
  for (final MapEntry(:key, :value) in override.entries) {
    final current = merged[key];
    if (value == null) {
      merged.remove(key);
    } else if (value is Map<String, Object?>) {
      merged[key] = mergeSingBoxJson(
        current is Map<String, Object?> ? current : const {},
        value,
      );
    } else {
      merged[key] = value;
    }
  }
  return merged;
}

const _builtInClashModes = ['Rule', 'Global', 'Direct'];

List<String> findClashModes(Map<String, Object?> config) {
  final modes = <String>{};
  void visit(Object? rules) {
    if (rules is! List) return;
    for (final rule in rules) {
      if (rule is! Map) continue;
      final mode = rule['clash_mode'];
      if (mode is String && mode.isNotEmpty) modes.add(mode);
      visit(rule['rules']);
    }
  }

  for (final section in ['route', 'dns']) {
    final value = config[section];
    if (value is Map) visit(value['rules']);
  }
  final ordered = [
    ...modes.where((mode) => !_builtInClashModes.contains(mode)).toList()
      ..sort(),
    ..._builtInClashModes.where(modes.contains),
  ];
  final defaultMode = switch (config['experimental']) {
    {'clash_api': {'default_mode': final String mode}} when mode.isNotEmpty =>
      mode,
    _ => 'Rule',
  };
  return [if (!ordered.contains(defaultMode)) defaultMode, ...ordered];
}

SingBoxConfig buildSingBoxConfig({
  required String profile,
  required SingBoxInjection injection,
}) {
  var config = parseSingBoxProfile(profile);
  final controller = '127.0.0.1:${injection.clashApiPort}';
  final local = injection.localInbounds?.call();
  if (local != null) {
    config['inbounds'] = _withLocalInbounds(config['inbounds'], local);
  }
  config = mergeSingBoxJson(config, {
    'log': {'level': injection.logLevel},
    'experimental': {
      'clash_api': {
        'external_controller': controller,
        'secret': injection.clashApiSecret,
      },
      'cache_file': {'enabled': true, 'path': ?injection.cacheFilePath},
    },
  });
  if (injection.platformTun) {
    config['inbounds'] = _withPlatformTun(config['inbounds'], injection);
  }
  if (injection.findProcess?.call() ?? false) {
    config = _withRouteDefault(config, 'find_process');
  }
  if (local != null && local.tun) {
    config = _withRouteDefault(config, 'auto_detect_interface');
  }
  final tailscale = findTailscaleEndpoints(config);
  final apiPort = injection.apiServicePort;
  final apiService = apiPort != null && tailscale.isNotEmpty
      ? '127.0.0.1:$apiPort'
      : null;
  if (apiPort != null && apiService != null) {
    config['services'] = [
      for (final service in config['services'] as List? ?? const [])
        if (service is! Map || service['tag'] != singBoxApiServiceTag) service,
      {
        'type': 'api',
        'tag': singBoxApiServiceTag,
        'listen': '127.0.0.1',
        'listen_port': apiPort,
        'secret': injection.clashApiSecret,
      },
    ];
  }
  if (injection.hijackDns?.call() ?? false) {
    config = _withDnsHijack(config);
  }
  final groupIcons = takeSingBoxGroupIcons(config);
  return SingBoxConfig(
    json: const JsonEncoder.withIndent('  ').convert(config),
    clashApiController: controller,
    clashApiSecret: injection.clashApiSecret,
    clashModes: findClashModes(config),
    tailscaleEndpoints: tailscale,
    apiServiceController: apiService,
    groupIcons: groupIcons,
  );
}

/// [buildSingBoxConfig] off the UI isolate for a long [profile].
Future<SingBoxConfig> buildSingBoxConfigOffUi({
  required String profile,
  required SingBoxInjection injection,
}) async {
  final settled = injection.settled();
  if (profile.length < singBoxOffloadChars) {
    return buildSingBoxConfig(profile: profile, injection: settled);
  }
  return _buildOff(profile, settled);
}

Future<SingBoxConfig> _buildOff(String profile, SingBoxInjection injection) =>
    Isolate.run(
      () => buildSingBoxConfig(profile: profile, injection: injection),
    );

/// The config a run kept from an earlier session runs; null without the
/// loopback Clash API [buildSingBoxConfig] injects.
SingBoxConfig? runningSingBoxConfig(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (decoded is! Map<String, Object?>) return null;
  final experimental = decoded['experimental'];
  final api = experimental is Map ? experimental['clash_api'] : null;
  if (api is! Map) return null;
  final controller = api['external_controller'];
  final secret = api['secret'];
  if (controller is! String || secret is! String) return null;
  if (!controller.startsWith('127.0.0.1:')) return null;
  return SingBoxConfig(
    json: json,
    clashApiController: controller,
    clashApiSecret: secret,
    clashModes: findClashModes(decoded),
    tailscaleEndpoints: findTailscaleEndpoints(decoded),
    apiServiceController: _apiServiceOf(decoded['services']),
    groupIcons: singBoxGroupIconsOf(decoded),
  );
}

String? _apiServiceOf(Object? services) {
  for (final service in services is List ? services : const []) {
    if (service case {
      'tag': singBoxApiServiceTag,
      'listen': '127.0.0.1',
      'listen_port': final int port,
    }) {
      return '127.0.0.1:$port';
    }
  }
  return null;
}

Future<SingBoxConfig?> runningSingBoxConfigOffUi(String json) {
  if (json.length < singBoxOffloadChars) {
    return Future.value(runningSingBoxConfig(json));
  }
  return Isolate.run(() => runningSingBoxConfig(json));
}

/// A profile as a run takes it.
typedef SingBoxProfile = ({String json, ConfigCounts counts});

/// Runs a profile's script on the config and returns what replaces it.
typedef SingBoxScriptRunner = Future<Map<String, Object?>> Function(
  String script,
  Map<String, Object?> config,
);

/// The profile with its override merged on, then the profile's [script]
/// given the merged config, whose returned object is what the run takes. The
/// app's own entries are written over that afterwards, so a script cannot move
/// the controller. [advanced], then [extend], is added to what it returns,
/// and then the app's own Tailscale node when [tailnet] has one and the config
/// so far has no tailscale endpoint.
Future<SingBoxProfile> scriptSingBoxProfile({
  required String profile,
  String? override,
  String? script,
  String? advanced,
  String? extend,
  SingBoxTailnet? tailnet,
  required SingBoxScriptRunner runScript,
}) async {
  final long =
      profile.length +
          (override?.length ?? 0) +
          (advanced?.length ?? 0) +
          (extend?.length ?? 0) >=
      singBoxOffloadChars;
  final config = long
      ? await _mergedOff(profile, override)
      : _mergedConfig(profile, override);
  final result = script == null ? config : await runScript(script, config);
  return long
      ? _profileOff(result, advanced, extend, tailnet)
      : _profileOf(result, advanced, extend, tailnet);
}

Future<Map<String, Object?>> _mergedOff(String profile, String? override) =>
    Isolate.run(() => _mergedConfig(profile, override));

Future<SingBoxProfile> _profileOff(
  Map<String, Object?> config,
  String? advanced,
  String? extend,
  SingBoxTailnet? tailnet,
) => Isolate.run(() => _profileOf(config, advanced, extend, tailnet));

Map<String, Object?> _mergedConfig(String profile, String? override) {
  var config = parseSingBoxProfile(profile);
  if (override != null && override.trim().isNotEmpty) {
    config = mergeSingBoxJson(config, parseSingBoxOverride(override));
  }
  return config;
}

SingBoxProfile _profileOf(
  Map<String, Object?> config,
  String? advanced,
  String? extend,
  SingBoxTailnet? tailnet,
) {
  final global = applySingBoxAdvanced(config, SingBoxAdvanced.parse(advanced));
  final extended = withSingBoxTailnet(
    extend == null || extend.trim().isEmpty
        ? global
        : extendSingBoxJson(global, parseSingBoxExtend(extend)),
    tailnet,
  );
  return (
    json: const JsonEncoder.withIndent('  ').convert(extended),
    counts: configCountsOf(extended),
  );
}

/// A list of objects a profile's extension adds to the config at [path].
/// Rules go ahead of the profile's own, which sing-box matches first; every
/// other entry is added after the profile's, in place of one with its tag.
enum SingBoxAddition {
  outbounds(['outbounds']),
  endpoints(['endpoints']),
  routeRules(['route', 'rules'], ahead: true),
  ruleSets(['route', 'rule_set']),
  dnsServers(['dns', 'servers']),
  dnsRules(['dns', 'rules'], ahead: true);

  const SingBoxAddition(this.path, {this.ahead = false});

  final List<String> path;
  final bool ahead;

  String get key => path.join('.');

  List<Map<String, Object?>> parse(String source) {
    if (source.trim().isEmpty) return const [];
    final Object? value;
    try {
      value = jsonDecode(source);
    } on FormatException catch (error) {
      throw ProfileConfigException(
        ProfileConfigError.extendNotJson,
        error.message,
      );
    }
    if (value is! List || value.any((item) => item is! Map<String, Object?>)) {
      throw ProfileConfigException(ProfileConfigError.extendNotList, key);
    }
    return [for (final item in value) item as Map<String, Object?>];
  }

  List<Map<String, Object?>> of(Map<String, Object?> config) {
    Object? value = config;
    for (final key in path) {
      value = value is Map ? value[key] : null;
    }
    return [
      if (value is List)
        for (final item in value)
          if (item is Map<String, Object?>) item,
    ];
  }

  Map<String, Object?> put(
    Map<String, Object?> config,
    List<Map<String, Object?>> items,
  ) {
    Map<String, Object?> at(Map<String, Object?> node, int depth) {
      final key = path[depth];
      final child = node[key];
      final Object value = depth == path.length - 1
          ? items
          : at(child is Map<String, Object?> ? child : const {}, depth + 1);
      final next = {...node};
      if (value is Iterable && value.isEmpty || value is Map && value.isEmpty) {
        next.remove(key);
      } else {
        next[key] = value;
      }
      return next;
    }

    return at(config, 0);
  }
}

Map<String, Object?> parseSingBoxExtend(String source) {
  final Object? value;
  try {
    value = jsonDecode(source);
  } on FormatException catch (error) {
    throw ProfileConfigException(
      ProfileConfigError.extendNotJson,
      error.message,
    );
  }
  if (value is! Map<String, Object?>) {
    throw const ProfileConfigException(ProfileConfigError.extendNotObject);
  }
  for (final addition in SingBoxAddition.values) {
    Object? node = value;
    for (final key in addition.path) {
      node = node is Map ? node[key] : null;
    }
    if (node == null) continue;
    if (node is! List || node.any((item) => item is! Map<String, Object?>)) {
      throw ProfileConfigException(
        ProfileConfigError.extendNotList,
        addition.key,
      );
    }
  }
  return value;
}

Map<String, Object?> editableSingBoxExtend(String source) {
  try {
    return parseSingBoxExtend(source);
  } on ProfileConfigException catch (error) {
    if (error.kind != ProfileConfigError.extendNotList) rethrow;
    return jsonDecode(source) as Map<String, Object?>;
  }
}

Map<String, Object?> extendSingBoxJson(
  Map<String, Object?> config,
  Map<String, Object?> extend,
) {
  var extended = config;
  for (final addition in SingBoxAddition.values) {
    final added = addition.of(extend);
    if (added.isEmpty) continue;
    final current = addition.of(extended);
    extended = addition.put(
      extended,
      addition.ahead
          ? _ahead(addition, current, added)
          : _byTag(current, added),
    );
  }
  return extended;
}

const _leadingRouteActions = {'sniff', 'resolve', 'hijack-dns'};

List<Map<String, Object?>> _ahead(
  SingBoxAddition addition,
  List<Map<String, Object?>> current,
  List<Map<String, Object?>> added,
) {
  final lead = addition == SingBoxAddition.routeRules
      ? current
            .takeWhile((rule) => _leadingRouteActions.contains(rule['action']))
            .length
      : 0;
  return [...current.take(lead), ...added, ...current.skip(lead)];
}

List<Map<String, Object?>> _byTag(
  List<Map<String, Object?>> current,
  List<Map<String, Object?>> added,
) {
  final merged = [...current];
  for (final item in added) {
    final tag = item['tag'];
    final index = tag is String
        ? merged.indexWhere((entry) => entry['tag'] == tag)
        : -1;
    if (index == -1) {
      merged.add(item);
    } else {
      merged[index] = item;
    }
  }
  return merged;
}

Map<String, Object?> parseSingBoxOverride(String source) {
  final Object? value;
  try {
    value = jsonDecode(source);
  } on FormatException catch (error) {
    throw ProfileConfigException(
      ProfileConfigError.overrideNotJson,
      error.message,
    );
  }
  if (value is! Map<String, Object?>) {
    throw const ProfileConfigException(ProfileConfigError.overrideNotObject);
  }
  return value;
}

Map<String, Object?> _withRouteDefault(
  Map<String, Object?> config,
  String key,
) {
  final route = config['route'];
  if (route is Map && route.containsKey(key)) return config;
  return mergeSingBoxJson(config, {
    'route': {key: true},
  });
}

/// sing-box sets `protocol` only from a sniff, so a DNS-only one goes first.
Map<String, Object?> _withDnsHijack(Map<String, Object?> config) {
  final Object? route = config['route'];
  final Object? rules = route is Map ? route['rules'] : null;
  if ((route != null && route is! Map) || (rules != null && rules is! List)) {
    return config;
  }
  final own = rules as List?;
  if (own != null && own.any(_hijacksDns)) return config;
  final tags = _tunTags(config['inbounds']);
  if (tags.isEmpty) return config;
  return {
    ...config,
    'route': {
      ...?(route as Map?)?.cast<String, Object?>(),
      'rules': [
        {
          'inbound': tags,
          'port': 53,
          'action': 'sniff',
          'sniffer': ['dns'],
        },
        {'inbound': tags, 'protocol': 'dns', 'action': 'hijack-dns'},
        ...?own,
      ],
    },
  };
}

bool _hijacksDns(Object? rule) => rule is Map && rule['action'] == 'hijack-dns';

List<String> _tunTags(Object? inbounds) {
  if (inbounds is! List) return const [];
  final taken = <String>{
    for (final inbound in inbounds)
      if (inbound is Map && inbound['tag'] is String) inbound['tag'] as String,
  };
  final tags = <String>[];
  for (var i = 0; i < inbounds.length; i++) {
    final Object? inbound = inbounds[i];
    if (inbound is! Map || inbound['type'] != 'tun') continue;
    final Object? own = inbound['tag'];
    if (own is String && own.isNotEmpty) {
      tags.add(own);
      continue;
    }
    var tag = singBoxTunTag;
    for (var n = 1; taken.contains(tag); n++) {
      tag = '$singBoxTunTag-$n';
    }
    taken.add(tag);
    inbounds[i] = {...inbound, 'tag': tag};
    tags.add(tag);
  }
  return tags;
}

List<Object?> _inboundList(Object? inbounds) {
  if (inbounds != null && inbounds is! List) {
    throw const ProfileConfigException(ProfileConfigError.inboundsNotList);
  }
  return <Object?>[...?inbounds as List?];
}

bool _hasTun(List<Object?> inbounds) =>
    inbounds.any((inbound) => inbound is Map && inbound['type'] == 'tun');

List<Object?> _withLocalInbounds(Object? inbounds, SingBoxLocalInbounds local) {
  final list = _inboundList(inbounds);
  if (!list.any((inbound) => inbound is Map && inbound['type'] == 'mixed')) {
    list.add({
      'type': 'mixed',
      'tag': singBoxMixedTag,
      'listen': local.allowLan ? '0.0.0.0' : '127.0.0.1',
      'listen_port': local.mixedPort,
    });
  }
  if (local.tun && !_hasTun(list)) {
    list.insert(0, {
      'type': 'tun',
      'tag': singBoxTunTag,
      'address': _tunAddresses,
      'auto_route': true,
      'strict_route': true,
    });
  }
  return list;
}

const _tunAddresses = ['172.19.0.1/30', 'fdfe:dcba:9876::1/126'];

List<Object?> _withPlatformTun(Object? inbounds, SingBoxInjection injection) {
  final list = _inboundList(inbounds);
  var hasTun = false;
  for (var i = 0; i < list.length; i++) {
    final inbound = list[i];
    if (inbound is Map<String, Object?> && inbound['type'] == 'tun') {
      hasTun = true;
      list[i] = _withPackages(inbound, injection);
    }
  }
  if (!hasTun) {
    final tun = <String, Object?>{
      'type': 'tun',
      'tag': singBoxTunTag,
      'address': _tunAddresses,
      'auto_route': true,
      'strict_route': true,
    };
    list.insert(0, _withPackages(tun, injection));
  }
  return list;
}

/// As sing-box's `daemon/instance.go` appends `OverrideOptions` to the TUN's.
Map<String, Object?> _withPackages(
  Map<String, Object?> inbound,
  SingBoxInjection injection,
) {
  final result = {...inbound};
  for (final (key, added) in [
    ('include_package', injection.includePackages),
    ('exclude_package', injection.excludePackages),
  ]) {
    if (added.isEmpty) continue;
    final own = result[key];
    result[key] = {
      if (own is List) ...own.whereType<String>(),
      ...added,
    }.toList();
  }
  return result;
}

String newClashApiSecret({Random? random}) {
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(24, (_) => source.nextInt(256));
  return base64Url.encode(bytes).replaceAll('=', '');
}

Future<int> pickLoopbackPort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}
