import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/models/tailscale.dart';

/// The `BackendState` names tailscale's ipn package reports.
MeshState meshStateOf(Object? backendState) => switch (backendState) {
  'NeedsLogin' => MeshState.needsLogin,
  'NeedsMachineAuth' => MeshState.needsApproval,
  'Running' => MeshState.running,
  'Stopped' => MeshState.stopped,
  'InUseOtherUser' => MeshState.failed,
  _ => MeshState.starting,
};

String _string(Object? value) => value is String ? value : '';

int _int(Object? value) => value is num ? value.toInt() : 0;

int _millis(Object? seconds) => _int(seconds) * 1000;

List<String> _stringsOf(Object? value) => [
  if (value is List)
    for (final item in value)
      if (item is String && item.isNotEmpty) item,
];

MeshPeer meshPeerOf(Map<Object?, Object?> peer) => MeshPeer(
  id: _string(peer['id']),
  name: _string(peer['name']),
  dnsName: _string(peer['dnsName']),
  addrs: _stringsOf(peer['addrs']),
  os: _string(peer['os']),
  online: peer['online'] == true,
  exitOption: peer['exitOption'] == true,
  lastSeen: _millis(peer['lastSeen']),
  keyExpiry: _millis(peer['keyExpiry']),
  rx: _int(peer['rx']),
  tx: _int(peer['tx']),
);

MeshStatus meshStatusOf(Map<Object?, Object?> endpoint) {
  final state = meshStateOf(endpoint['backendState']);
  final authUrl = _string(endpoint['authUrl']);
  final self = endpoint['self'];
  return MeshStatus(
    endpoint: _string(endpoint['tag']),
    state: state,
    login: authUrl.isNotEmpty
        ? MeshLoginReady(authUrl)
        : state == MeshState.needsLogin
        ? const MeshLoginFetching()
        : const MeshLoginIdle(),
    name: _string(endpoint['networkName']),
    own: self is Map<Object?, Object?> ? meshPeerOf(self) : null,
    exitNode: _string(endpoint['exitNode']),
    peers: [
      for (final peer in endpoint['peers'] as List? ?? const [])
        if (peer is Map<Object?, Object?>) meshPeerOf(peer),
    ],
  );
}

List<MeshStatus> meshStatusesOf(Object? update) => [
  if (update is List)
    for (final endpoint in update)
      if (endpoint is Map<Object?, Object?>) meshStatusOf(endpoint),
];

MeshPingResult meshPingOf(Map<Object?, Object?> result) {
  final relay = _string(result['peerRelay']);
  final direct = result['direct'] == true;
  final latency = result['latencyMs'];
  return MeshPingResult(
    latency: Duration(
      microseconds: latency is num ? (latency * 1000).round() : 0,
    ),
    path: direct
        ? MeshPath.direct
        : relay.isNotEmpty
        ? MeshPath.peer
        : MeshPath.relay,
    via: direct
        ? _string(result['endpoint'])
        : relay.isNotEmpty
        ? relay
        : _string(result['derpRegion']),
  );
}

/// An untagged endpoint is empty.
List<String> findTailscaleEndpoints(Map<String, Object?> config) => [
  for (final endpoint in config['endpoints'] as List? ?? const [])
    if (endpoint is Map && endpoint['type'] == 'tailscale')
      _string(endpoint['tag']),
];

/// The rule and group target that stands for the run's Tailscale endpoint,
/// as FlClash names its own.
const tailscaleOutbound = 'TAILSCALE';
const tailnetEndpointTag = 'mewbox-tailscale';
const tailnetDnsTag = 'mewbox-tailscale-dns';
const tailnetLocalDnsTag = 'mewbox-local-dns';

/// The app's Tailscale node as a run of one profile takes it, with the
/// outbound that profile has it reach the control server through.
typedef SingBoxTailnet = ({TailscaleSettings settings, String? detour});

Map<String, Object?> tailnetEndpointOf(
  TailscaleSettings settings, {
  String? detour,
}) => {
  'type': 'tailscale',
  'tag': tailnetEndpointTag,
  if (settings.hostname.isNotEmpty) 'hostname': settings.hostname,
  if (settings.authKey.isNotEmpty) 'auth_key': settings.authKey,
  if (settings.controlUrl.isNotEmpty) 'control_url': settings.controlUrl,
  if (settings.ephemeral) 'ephemeral': true,
  if (settings.acceptRoutes) 'accept_routes': true,
  if (settings.exitNode.isNotEmpty) 'exit_node': settings.exitNode,
  if (settings.exitNodeAllowLanAccess) 'exit_node_allow_lan_access': true,
  if (settings.advertiseRoutes.isNotEmpty)
    'advertise_routes': settings.advertiseRoutes,
  'detour': ?detour,
};

/// The outbound and endpoint tags of [config].
Set<String> singBoxOutboundTags(Map<String, Object?> config) => {
  for (final section in ['outbounds', 'endpoints'])
    for (final item in config[section] as List? ?? const [])
      if (item case {'tag': final String tag} when tag.isNotEmpty) tag,
};

/// The groups and nodes, each tag with its type, the app's node can reach
/// the control server through.
typedef TailnetProxies = ({
  Map<String, String> groups,
  Map<String, String> nodes,
});

extension TailnetTargets on TailnetProxies {
  bool contains(String name) =>
      groups.containsKey(name) || nodes.containsKey(name);
}

TailnetProxies tailnetProxiesOf(Map<String, Object?> config) {
  const groupTypes = {'selector', 'urltest'};
  const unusable = {'direct', 'block', 'dns', 'tailscale'};
  final groups = <String, String>{};
  final nodes = <String, String>{};
  for (final section in ['outbounds', 'endpoints']) {
    for (final item in config[section] as List? ?? const []) {
      if (item case {
        'tag': final String tag,
        'type': final String type,
      } when tag.isNotEmpty && !unusable.contains(type)) {
        (groupTypes.contains(type) ? groups : nodes)[tag] = type;
      }
    }
  }
  return (groups: groups, nodes: nodes);
}

/// [config] with the app's node added when [tailnet] is on and the profile
/// brings no tailscale endpoint of its own, then every [tailscaleOutbound]
/// target pointed at the first tailscale endpoint, or dropped without one.
Map<String, Object?> withSingBoxTailnet(
  Map<String, Object?> config,
  SingBoxTailnet? tailnet,
) {
  var result = config;
  if (tailnet != null &&
      tailnet.settings.enable &&
      findTailscaleEndpoints(config).isEmpty) {
    result = _addTailnet(config, tailnet);
  }
  return resolveTailscaleTargets(result);
}

Map<String, Object?> _addTailnet(
  Map<String, Object?> config,
  SingBoxTailnet tailnet,
) {
  final detour = tailnet.detour;
  final endpoint = tailnetEndpointOf(
    tailnet.settings,
    detour: detour != null && singBoxOutboundTags(config).contains(detour)
        ? detour
        : null,
  );
  final dns = _mapOf(config['dns']);
  final servers = _mapsOf(dns['servers']);
  final route = _mapOf(config['route']);
  final rules = _mapsOf(route['rules']);
  final lead = rules.indexWhere(
    (rule) =>
        !const {'sniff', 'resolve', 'hijack-dns'}.contains(rule['action']),
  );
  final at = lead == -1 ? rules.length : lead;
  return {
    ...config,
    'endpoints': [..._mapsOf(config['endpoints']), endpoint],
    'dns': {
      ...dns,
      'servers': [
        if (servers.isEmpty) {'type': 'local', 'tag': tailnetLocalDnsTag},
        ...servers,
        {
          'type': 'tailscale',
          'tag': tailnetDnsTag,
          'endpoint': tailnetEndpointTag,
        },
      ],
      'rules': [
        {
          'preferred_by': [tailnetDnsTag],
          'action': 'route',
          'server': tailnetDnsTag,
        },
        ..._mapsOf(dns['rules']),
      ],
    },
    'route': {
      ...route,
      'rules': [
        ...rules.take(at),
        {
          'preferred_by': [tailnetEndpointTag],
          'action': 'route',
          'outbound': tailnetEndpointTag,
        },
        ...rules.skip(at),
      ],
    },
  };
}

/// Rules, a final outbound and groups that name [tailscaleOutbound] go to
/// the first tailscale endpoint, unless an outbound carries that tag itself.
Map<String, Object?> resolveTailscaleTargets(Map<String, Object?> config) {
  if (!_namesTailscale(config)) return config;
  if (singBoxOutboundTags(config).contains(tailscaleOutbound)) return config;
  final target = findTailscaleEndpoints(
    config,
  ).where((tag) => tag.isNotEmpty).firstOrNull;
  if (target == null) return _withoutOutbounds(config, {tailscaleOutbound});
  final result = {...config};
  final route = _mapOf(config['route']);
  if (route.isNotEmpty) {
    final next = {...route};
    if (route['rules'] is List) {
      next['rules'] = [
        for (final rule in route['rules'] as List)
          if (rule is Map && rule['outbound'] == tailscaleOutbound)
            {...rule, 'outbound': target}
          else
            rule,
      ];
    }
    if (route['final'] == tailscaleOutbound) next['final'] = target;
    result['route'] = next;
  }
  if (config['outbounds'] is List) {
    result['outbounds'] = [
      for (final outbound in config['outbounds'] as List)
        if (outbound is Map<String, Object?>)
          _groupWithTarget(outbound, target)
        else
          outbound,
    ];
  }
  return result;
}

Map<String, Object?> _groupWithTarget(
  Map<String, Object?> outbound,
  String target,
) {
  final members = outbound['outbounds'];
  if (members is! List || !members.contains(tailscaleOutbound)) {
    return outbound;
  }
  return {
    ...outbound,
    'outbounds': [
      for (final member in members)
        member == tailscaleOutbound ? target : member,
    ],
    if (outbound['default'] == tailscaleOutbound) 'default': target,
  };
}

/// sing-box refuses a group left with no member ("missing tags",
/// protocol/group/selector.go, urltest.go), so a group emptied here goes too;
/// a rule sending to a removed tag is dropped, and a final, default or detour
/// naming one is unset, leaving sing-box's own default.
Map<String, Object?> _withoutOutbounds(
  Map<String, Object?> config,
  Set<String> gone,
) {
  final removed = {...gone};
  var outbounds = config['outbounds'] is List
      ? config['outbounds'] as List
      : const <Object?>[];
  while (true) {
    final emptied = <String>{};
    outbounds = [
      for (final outbound in outbounds)
        if (outbound is! Map<String, Object?>)
          outbound
        else if (!removed.contains(outbound['tag']))
          _groupWithout(outbound, removed, emptied),
    ];
    if (emptied.isEmpty) break;
    removed.addAll(emptied);
  }
  Object? unset(Object? item, String key) =>
      item is Map<String, Object?> && removed.contains(item[key])
      ? ({...item}..remove(key))
      : item;
  final result = {...config};
  if (config['outbounds'] is List) {
    result['outbounds'] = [
      for (final outbound in outbounds)
        unset(unset(outbound, 'default'), 'detour'),
    ];
  }
  if (config['endpoints'] is List) {
    result['endpoints'] = [
      for (final endpoint in config['endpoints'] as List)
        unset(endpoint, 'detour'),
    ];
  }
  final route = _mapOf(config['route']);
  if (route.isNotEmpty) {
    final next = {...route};
    if (removed.contains(route['final'])) next.remove('final');
    if (route['rules'] is List) {
      next['rules'] = [
        for (final rule in route['rules'] as List)
          if (rule is! Map || !removed.contains(rule['outbound'])) rule,
      ];
    }
    if (route['rule_set'] is List) {
      next['rule_set'] = [
        for (final ruleSet in route['rule_set'] as List)
          unset(ruleSet, 'download_detour'),
      ];
    }
    result['route'] = next;
  }
  final dns = _mapOf(config['dns']);
  if (dns['servers'] is List) {
    result['dns'] = {
      ...dns,
      'servers': [
        for (final server in dns['servers'] as List) unset(server, 'detour'),
      ],
    };
  }
  return result;
}

Map<String, Object?> _groupWithout(
  Map<String, Object?> outbound,
  Set<String> removed,
  Set<String> emptied,
) {
  final members = outbound['outbounds'];
  if (members is! List || !members.any(removed.contains)) return outbound;
  final kept = [
    for (final member in members)
      if (!removed.contains(member)) member,
  ];
  final tag = outbound['tag'];
  if (kept.isEmpty && tag is String) emptied.add(tag);
  return {...outbound, 'outbounds': kept};
}

bool _namesTailscale(Map<String, Object?> config) {
  final route = config['route'];
  if (route is Map) {
    if (route['final'] == tailscaleOutbound) return true;
    final rules = route['rules'];
    if (rules is List &&
        rules.any(
          (rule) => rule is Map && rule['outbound'] == tailscaleOutbound,
        )) {
      return true;
    }
  }
  final outbounds = config['outbounds'];
  return outbounds is List &&
      outbounds.any(
        (outbound) =>
            outbound is Map &&
            outbound['outbounds'] is List &&
            (outbound['outbounds'] as List).contains(tailscaleOutbound),
      );
}

Map<String, Object?> _mapOf(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Map<String, Object?>> _mapsOf(Object? value) => [
  if (value is List)
    for (final item in value)
      if (item is Map<String, Object?>) item,
];

/// libbox's CommandClient for the running config's tailscale endpoints.
abstract interface class SingBoxTailnetHost {
  Stream<List<MeshStatus>> watch();

  /// An empty [peer] clears the exit node.
  Future<void> setExitNode(String endpoint, String peer);

  Future<void> logout(String endpoint);

  Future<MeshPingResult> ping(
    String endpoint,
    String address,
    Duration timeout,
  );
}
