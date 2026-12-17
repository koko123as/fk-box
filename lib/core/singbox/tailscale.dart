import 'package:mew_box/core/api/dto.dart';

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
