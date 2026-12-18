import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:mew_box/common/file.dart';
import 'package:path/path.dart' as p;

import 'config.dart';

const singBoxAdvancedDnsTag = 'global-dns';
const singBoxAdvancedBootstrapTag = 'global-dns-bootstrap';
const singBoxAdvancedFakeIpTag = 'global-fakeip';

/// The pages under Advanced configuration that add to every profile's run,
/// each kept under [key] with its own `enabled` switch.
enum SingBoxAdvancedSection {
  dns('dns'),
  rules('rules'),
  proxies('proxies'),
  ruleSets('rule_sets');

  const SingBoxAdvancedSection(this.key);

  final String key;
}

/// A DNS option the DNS page writes over the profile's own `dns` when set.
enum SingBoxDnsOption {
  strategy('strategy'),
  disableCache('disable_cache'),
  disableExpire('disable_expire'),
  independentCache('independent_cache'),
  optimistic('optimistic'),
  reverseMapping('reverse_mapping'),
  cacheCapacity('cache_capacity'),
  timeout('timeout'),
  clientSubnet('client_subnet');

  const SingBoxDnsOption(this.key);

  final String key;
}

const singBoxDnsStrategies = [
  'prefer_ipv4',
  'prefer_ipv6',
  'ipv4_only',
  'ipv6_only',
];

/// What the global advanced pages hold, as the JSON object they save.
final class SingBoxAdvanced {
  final Map<String, Object?> json;

  const SingBoxAdvanced([this.json = const {}]);

  /// An unreadable file holds nothing, so no run fails on it.
  factory SingBoxAdvanced.parse(String? source) {
    if (source == null || source.trim().isEmpty) return const SingBoxAdvanced();
    try {
      final value = jsonDecode(source);
      if (value is Map<String, Object?>) return SingBoxAdvanced(value);
    } on FormatException {
      return const SingBoxAdvanced();
    }
    return const SingBoxAdvanced();
  }

  bool get isEmpty => json.isEmpty;

  String encode() =>
      isEmpty ? '' : const JsonEncoder.withIndent('  ').convert(json);

  Map<String, Object?> section(SingBoxAdvancedSection section) {
    final value = json[section.key];
    return value is Map<String, Object?> ? value : const {};
  }

  bool enabled(SingBoxAdvancedSection section) =>
      this.section(section)['enabled'] == true;

  Object? value(SingBoxAdvancedSection section, String key) =>
      this.section(section)[key];

  String text(SingBoxAdvancedSection section, String key) {
    final value = this.value(section, key);
    return value is String ? value : '';
  }

  List<String> strings(SingBoxAdvancedSection section, String key) {
    final value = this.value(section, key);
    return [
      if (value is List)
        for (final item in value)
          if (item is String && item.isNotEmpty) item,
    ];
  }

  List<Map<String, Object?>> objects(
    SingBoxAdvancedSection section,
    String key,
  ) {
    final value = this.value(section, key);
    return [
      if (value is List)
        for (final item in value)
          if (item is Map<String, Object?>) item,
    ];
  }

  /// A null, false, empty text or empty list [value] removes [key].
  SingBoxAdvanced put(
    SingBoxAdvancedSection section,
    String key,
    Object? value,
  ) {
    final next = {...this.section(section)};
    final empty =
        value == null ||
        value == false ||
        value is String && value.isEmpty ||
        value is List && value.isEmpty;
    if (empty) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    final json = {...this.json};
    if (next.isEmpty) {
      json.remove(section.key);
    } else {
      json[section.key] = next;
    }
    return SingBoxAdvanced(json);
  }

  /// A DNS option keeps false, as it then turns the profile's own value off.
  SingBoxAdvanced putDnsOption(SingBoxDnsOption option, Object? value) {
    final next = {...section(SingBoxAdvancedSection.dns)};
    if (value == null || value is String && value.isEmpty) {
      next.remove(option.key);
    } else {
      next[option.key] = value;
    }
    final json = {...this.json};
    if (next.isEmpty) {
      json.remove(SingBoxAdvancedSection.dns.key);
    } else {
      json[SingBoxAdvancedSection.dns.key] = next;
    }
    return SingBoxAdvanced(json);
  }
}

/// Splits what a list field was typed as, by commas, spaces or new lines.
List<String> splitSingBoxValues(String text) => [
  for (final item in text.split(RegExp(r'[,\s]+')))
    if (item.isNotEmpty) item,
];

/// The DNS server an address the DNS page takes stands for, null when it
/// names none: `local`, `dhcp://auto`, a bare host for UDP, or a `udp`,
/// `tcp`, `tls`, `quic`, `https` or `h3` URL.
Map<String, Object?>? singBoxDnsServerOf(
  String address, {
  required String tag,
  String? resolver,
}) {
  final value = address.trim();
  if (value.isEmpty) return null;
  if (value == 'local' || value == 'system') {
    return {'type': 'local', 'tag': tag};
  }
  final uri = Uri.tryParse(_urlOf(value));
  if (uri == null || uri.host.isEmpty) return null;
  final type = switch (uri.scheme) {
    'udp' ||
    'tcp' ||
    'tls' ||
    'quic' ||
    'https' ||
    'h3' ||
    'dhcp' => uri.scheme,
    _ => null,
  };
  if (type == null) return null;
  if (type == 'dhcp') {
    return {
      'type': 'dhcp',
      'tag': tag,
      if (uri.host != 'auto') 'interface': uri.host,
    };
  }
  final web = type == 'https' || type == 'h3';
  return {
    'type': type,
    'tag': tag,
    'server': uri.host,
    if (uri.hasPort) 'server_port': uri.port,
    if (web && uri.path.isNotEmpty && uri.path != '/dns-query')
      'path': uri.path,
    if (resolver != null && InternetAddress.tryParse(uri.host) == null)
      'domain_resolver': resolver,
  };
}

/// sing-box's `server` takes a bare IPv6 address, a URL only a bracketed one.
String _urlOf(String address) {
  if (address.contains('://')) return address;
  final ip = InternetAddress.tryParse(address);
  return ip?.type == InternetAddressType.IPv6
      ? 'udp://[$address]'
      : 'udp://$address';
}

/// sing-box 1.14 dials a server given by domain only via `domain_resolver`.
bool singBoxDnsServerIsDomain(String address) {
  final server = singBoxDnsServerOf(address, tag: '')?['server'];
  return server is String && InternetAddress.tryParse(server) == null;
}

/// [config] with what the enabled sections of [advanced] add to it, placed
/// as [SingBoxAddition] places a profile extension's.
Map<String, Object?> applySingBoxAdvanced(
  Map<String, Object?> config,
  SingBoxAdvanced advanced,
) {
  var next = config;
  var proxies = const <String>{};
  if (advanced.enabled(SingBoxAdvancedSection.proxies)) {
    (next, proxies) = _applyProxies(next, advanced);
  }
  if (advanced.enabled(SingBoxAdvancedSection.ruleSets)) {
    next = _applyRuleSets(next, advanced);
  }
  if (advanced.enabled(SingBoxAdvancedSection.dns)) {
    next = _applyDns(next, advanced);
  }
  if (advanced.enabled(SingBoxAdvancedSection.rules)) {
    next = _applyRules(next, advanced);
  }
  return proxies.isEmpty ? next : _withKnownResolvers(next, proxies);
}

Map<String, Object?> _applyRuleSets(
  Map<String, Object?> config,
  SingBoxAdvanced advanced,
) {
  final outbounds = singBoxTagsOf(config).outbounds.toSet();
  final items = advanced.objects(SingBoxAdvancedSection.ruleSets, 'items');
  return _added(config, SingBoxAddition.ruleSets, [
    for (final item in items)
      _named(item['download_detour'], outbounds)
          ? item
          : ({...item}..remove('download_detour')),
  ]);
}

/// Without its `domain_resolver` sing-box resolves as the route defaults.
Map<String, Object?> _withKnownResolvers(
  Map<String, Object?> config,
  Set<String> proxies,
) {
  final servers = _tagsOf(SingBoxAddition.dnsServers.of(config)).toSet();
  bool keeps(Map<String, Object?> item) =>
      !proxies.contains(item['tag']) ||
      _named(_resolverOf(item['domain_resolver']), servers);
  var next = config;
  for (final addition in [
    SingBoxAddition.outbounds,
    SingBoxAddition.endpoints,
  ]) {
    next = addition.put(next, [
      for (final item in addition.of(next))
        if (keeps(item))
          item
        else
          {...item}..remove('domain_resolver'),
    ]);
  }
  return next;
}

Map<String, Object?> _added(
  Map<String, Object?> config,
  SingBoxAddition addition,
  List<Map<String, Object?>> added,
) {
  if (added.isEmpty) return config;
  return extendSingBoxJson(config, addition.put(const {}, added));
}

const _groupTypes = {'selector', 'urltest'};

(Map<String, Object?>, Set<String>) _applyProxies(
  Map<String, Object?> config,
  SingBoxAdvanced advanced,
) {
  const section = SingBoxAdvancedSection.proxies;
  final own = singBoxTagsOf(config).outbounds.toSet();
  bool resolves(Map<String, Object?> item, Set<String> tags) {
    if (!_named(item['detour'], tags)) return false;
    final members = item['outbounds'];
    return !_groupTypes.contains(item['type']) ||
        members is List && members.whereType<String>().any(tags.contains);
  }

  final proxies = [
    ...advanced.objects(section, 'outbounds'),
    ...advanced.objects(section, 'endpoints'),
  ];
  final kept = _kept(own, proxies, resolves);
  final tags = {...own, ..._tagsOf(kept)};
  final outbounds = [
    for (final item in advanced.objects(section, 'outbounds'))
      if (kept.contains(item)) _withMembers(item, tags),
  ];
  final endpoints = [
    for (final item in advanced.objects(section, 'endpoints'))
      if (kept.contains(item)) item,
  ];
  var next = _added(config, SingBoxAddition.outbounds, outbounds);
  next = _added(next, SingBoxAddition.endpoints, endpoints);
  final added = _tagsOf(kept);
  if (advanced.value(section, 'join_selectors') != true || added.isEmpty) {
    return (next, added.toSet());
  }
  final joined = [
    for (final outbound in SingBoxAddition.outbounds.of(next))
      if (outbound['type'] == 'selector' && !added.contains(outbound['tag']))
        _joined(outbound, added)
      else
        outbound,
  ];
  return (SingBoxAddition.outbounds.put(next, joined), added.toSet());
}

Map<String, Object?> _withMembers(
  Map<String, Object?> group,
  Set<String> tags,
) {
  final members = group['outbounds'];
  if (!_groupTypes.contains(group['type']) || members is! List) return group;
  return {
    for (final MapEntry(:key, :value) in group.entries)
      if (key != 'default' || _named(value, tags)) key: value,
    'outbounds': members.whereType<String>().where(tags.contains).toList(),
  };
}

Map<String, Object?> _joined(Map<String, Object?> selector, List<String> tags) {
  final listed = selector['outbounds'];
  return {
    ...selector,
    'outbounds': {
      if (listed is List) ...listed.whereType<String>(),
      ...tags,
    }.toList(),
  };
}

Map<String, Object?> _applyDns(
  Map<String, Object?> config,
  SingBoxAdvanced advanced,
) {
  const section = SingBoxAdvancedSection.dns;
  final nameservers = advanced.strings(section, 'nameservers');
  final bootstrap = _bootstrapOf(
    advanced.text(section, 'bootstrap'),
    needed: nameservers.any(singBoxDnsServerIsDomain),
  );
  final servers = <Map<String, Object?>>[];
  for (final (index, address) in nameservers.indexed) {
    final server = singBoxDnsServerOf(
      address,
      tag: '$singBoxAdvancedDnsTag-${index + 1}',
      resolver: singBoxAdvancedBootstrapTag,
    );
    if (server != null) servers.add(server);
  }
  final fakeIp = advanced.value(section, 'fakeip') == true;
  final filter = advanced.strings(section, 'fakeip_filter');
  final inet4 = advanced.text(section, 'fakeip_inet4_range');
  final inet6 = advanced.text(section, 'fakeip_inet6_range');
  final generated = [
    ...servers,
    ?bootstrap,
    if (fakeIp)
      {
        'type': 'fakeip',
        'tag': singBoxAdvancedFakeIpTag,
        'inet4_range': inet4.isEmpty ? '198.18.0.0/15' : inet4,
        if (inet6.isNotEmpty) 'inet6_range': inet6,
      },
  ];
  final known = singBoxTagsOf(config);
  final outbounds = known.outbounds.toSet();
  final ruleSets = known.ruleSets.toSet();
  final ownServers = {
    ..._tagsOf(SingBoxAddition.dnsServers.of(config)),
    ..._tagsOf(generated),
  };
  bool resolves(Map<String, Object?> server, Set<String> tags) =>
      _named(server['detour'], outbounds) &&
      _named(_resolverOf(server['domain_resolver']), tags);
  final added = _kept(
    ownServers,
    advanced.objects(section, 'servers'),
    resolves,
  );
  final serverTags = {...ownServers, ..._tagsOf(added)};
  bool names(Map<String, Object?> rule) =>
      _named(rule['server'], serverTags) &&
      _namesAll(rule['outbound'], outbounds) &&
      _namesAll(rule['rule_set'], ruleSets);
  const query = {
    'query_type': ['A', 'AAAA'],
  };
  final rules = [
    for (final rule in advanced.objects(section, 'rules'))
      if (_resolvable(rule, names)) rule,
    if (fakeIp && filter.isEmpty)
      {...query, 'server': singBoxAdvancedFakeIpTag}
    else if (fakeIp)
      {
        'type': 'logical',
        'mode': 'and',
        'rules': [
          query,
          {'domain_suffix': filter, 'invert': true},
        ],
        'server': singBoxAdvancedFakeIpTag,
      },
  ];
  var next = _added(config, SingBoxAddition.dnsServers, [
    ...generated,
    ...added,
  ]);
  next = _added(next, SingBoxAddition.dnsRules, rules);
  final current = next['dns'];
  final dns = <String, Object?>{
    if (current is Map<String, Object?>) ...current,
  };
  if (servers.isNotEmpty) dns['final'] = servers.first['tag'];
  for (final option in SingBoxDnsOption.values) {
    final value = advanced.value(section, option.key);
    if (value != null) dns[option.key] = value;
  }
  _settleOptimistic(dns, advanced);
  return {...next, if (dns.isNotEmpty) 'dns': dns};
}

/// A bootstrap given by domain would itself need one, as `local` does not.
Map<String, Object?>? _bootstrapOf(String address, {required bool needed}) {
  final named = singBoxDnsServerIsDomain(address)
      ? null
      : singBoxDnsServerOf(address, tag: singBoxAdvancedBootstrapTag);
  if (named != null || !needed) return named;
  return {'type': 'local', 'tag': singBoxAdvancedBootstrapTag};
}

const _cacheOffOptions = [
  SingBoxDnsOption.disableCache,
  SingBoxDnsOption.disableExpire,
];

/// sing-box's `dns/router.go` refuses `optimistic` beside either cache switch;
/// what the page set wins, its cache switches over its `optimistic`.
void _settleOptimistic(Map<String, Object?> dns, SingBoxAdvanced advanced) {
  final value = dns[SingBoxDnsOption.optimistic.key];
  final optimistic = value == true || value is Map && value['enabled'] == true;
  final cacheOff = [
    for (final option in _cacheOffOptions)
      if (dns[option.key] == true) option,
  ];
  if (!optimistic || cacheOff.isEmpty) return;
  bool pageSets(SingBoxDnsOption option) =>
      advanced.value(SingBoxAdvancedSection.dns, option.key) != null;
  if (cacheOff.any(pageSets)) {
    dns.remove(SingBoxDnsOption.optimistic.key);
  } else if (pageSets(SingBoxDnsOption.optimistic)) {
    for (final option in cacheOff) {
      dns.remove(option.key);
    }
  }
}

Object? _resolverOf(Object? value) => value is Map ? value['server'] : value;

bool _named(Object? tag, Set<String> tags) =>
    tag is! String || tags.contains(tag);

bool _namesAll(Object? value, Set<String> tags) => switch (value) {
  final String tag => tags.contains(tag),
  final List<Object?> list => list.whereType<String>().every(tags.contains),
  _ => true,
};

bool _resolvable(
  Map<String, Object?> rule,
  bool Function(Map<String, Object?> rule) names,
) {
  if (!names(rule)) return false;
  final nested = rule['rules'];
  if (nested is List) {
    for (final inner in nested.whereType<Map<String, Object?>>()) {
      if (!_resolvable(inner, names)) return false;
    }
  }
  return true;
}

List<Map<String, Object?>> _kept(
  Set<String> known,
  List<Map<String, Object?>> items,
  bool Function(Map<String, Object?> item, Set<String> tags) resolves,
) {
  var kept = items;
  while (true) {
    final tags = {...known, ..._tagsOf(kept)};
    final next = [
      for (final item in kept)
        if (resolves(item, tags)) item,
    ];
    if (next.length == kept.length) return kept;
    kept = next;
  }
}

Map<String, Object?> _applyRules(
  Map<String, Object?> config,
  SingBoxAdvanced advanced,
) {
  final outbounds = {
    for (final addition in [
      SingBoxAddition.outbounds,
      SingBoxAddition.endpoints,
    ])
      for (final item in addition.of(config))
        if (item['tag'] case final String tag) tag,
  };
  final ruleSets = {
    for (final item in SingBoxAddition.ruleSets.of(config))
      if (item['tag'] case final String tag) tag,
  };
  bool resolvable(Map<String, Object?> rule) {
    final outbound = rule['outbound'];
    if (outbound is String && !outbounds.contains(outbound)) return false;
    final sets = switch (rule['rule_set']) {
      final String tag => [tag],
      final List<Object?> tags => tags.whereType<String>(),
      _ => const <String>[],
    };
    if (!sets.every(ruleSets.contains)) return false;
    final nested = rule['rules'];
    return nested is! List ||
        nested.whereType<Map<String, Object?>>().every(resolvable);
  }

  return _added(config, SingBoxAddition.routeRules, [
    for (final rule in advanced.objects(SingBoxAdvancedSection.rules, 'items'))
      if (resolvable(rule)) rule,
  ]);
}

typedef SingBoxTags = ({List<String> outbounds, List<String> ruleSets});

const SingBoxTags noSingBoxTags = (outbounds: [], ruleSets: []);

SingBoxTags singBoxTagsOf(Map<String, Object?> config) => (
  outbounds: _tagsOf([
    ...SingBoxAddition.outbounds.of(config),
    ...SingBoxAddition.endpoints.of(config),
  ]),
  ruleSets: _tagsOf(SingBoxAddition.ruleSets.of(config)),
);

List<String> _tagsOf(List<Map<String, Object?>> items) => [
  for (final item in items)
    if (item['tag'] case final String tag when tag.isNotEmpty) tag,
];

const singBoxRuleSetDirectory = 'rule-sets';

/// Where an elevated core reads [name], see `.agents/architecture.md`.
Future<String> importSingBoxRuleSet(
  String name,
  List<int> bytes,
  String coreDirectory,
) async {
  final directory = Directory(p.join(coreDirectory, singBoxRuleSetDirectory));
  await directory.create(recursive: true);
  final stem = p.basenameWithoutExtension(name);
  final suffix = p.extension(name);
  for (var n = 0; ; n++) {
    final fileName = n == 0 ? '$stem$suffix' : '$stem-$n$suffix';
    final target = File(p.join(directory.path, fileName));
    final relative = p.join(singBoxRuleSetDirectory, fileName);
    if (!await target.exists()) {
      await target.writeAsBytesAtomically(bytes);
      return relative;
    }
    if (const ListEquality<int>().equals(await target.readAsBytes(), bytes)) {
      return relative;
    }
  }
}

String? singBoxRuleSetFormatOf(String path) => switch (p.extension(path)) {
  '.json' => 'source',
  '.srs' => 'binary',
  _ => null,
};

bool singBoxRuleSetOutside(String path, String coreDirectory) =>
    p.isAbsolute(path) && !p.isWithin(coreDirectory, path);
