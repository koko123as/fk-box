part of 'dto.dart';

enum MeshState {
  starting,
  needsLogin,
  needsApproval,
  running,
  stopped,
  failed,
}

enum MeshPath {
  direct,
  relay,
  peer,
}

@immutable
class MeshPeer {
  final String id;
  final String name;
  final String dnsName;
  final List<String> addrs;
  final String os;
  final bool online;
  final bool exitOption;

  /// Unix milliseconds; zero when unknown.
  final int lastSeen;

  /// Unix milliseconds; zero when the key does not expire.
  final int keyExpiry;
  final List<String> routes;
  final int rx;
  final int tx;

  const MeshPeer({
    required this.id,
    required this.name,
    this.dnsName = '',
    this.addrs = const [],
    this.os = '',
    this.online = false,
    this.exitOption = false,
    this.lastSeen = 0,
    this.keyExpiry = 0,
    this.routes = const [],
    this.rx = 0,
    this.tx = 0,
  });

}

sealed class MeshLogin {
  const MeshLogin();
}

final class MeshLoginIdle extends MeshLogin {
  const MeshLoginIdle();
}

final class MeshLoginFetching extends MeshLogin {
  const MeshLoginFetching();
}

final class MeshLoginReady extends MeshLogin {
  const MeshLoginReady(this.url);

  final String url;
}

final class MeshLoginFailed extends MeshLogin {
  const MeshLoginFailed(this.error);

  final String error;
}

@immutable
class MeshStatus {
  /// The tag of the sing-box endpoint this tailnet runs on.
  final String endpoint;
  final MeshState state;
  final MeshLogin login;
  final String error;

  /// The tailnet's name.
  final String name;
  final MeshPeer? own;

  /// The `id` of the exit node in use, empty for none.
  final String exitNode;
  final List<MeshPeer> peers;

  const MeshStatus({
    this.endpoint = '',
    required this.state,
    this.login = const MeshLoginIdle(),
    this.error = '',
    this.name = '',
    this.own,
    this.exitNode = '',
    this.peers = const [],
  });


  String get loginUrl => switch (login) {
    MeshLoginReady(:final url) => url,
    _ => '',
  };

  String get loginError => switch (login) {
    MeshLoginFailed(:final error) => error,
    _ => '',
  };

  int get onlineCount => peers.where((peer) => peer.online).length;

  MeshPeer? get exitPeer =>
      peers.where((peer) => peer.id == exitNode).firstOrNull;
}

@immutable
class MeshPingResult {
  final Duration latency;
  final MeshPath path;

  /// The address, relay region or relaying peer, as [path] says.
  final String via;

  const MeshPingResult({
    required this.latency,
    required this.path,
    this.via = '',
  });

}
