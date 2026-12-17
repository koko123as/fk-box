import 'dart:async';

import 'package:collection/collection.dart';
import 'package:mew_box/enum/enum.dart';

import 'dto.dart';

/// The options `config.apply` and `config.patch` carry to the Core.
final class CoreOptionsArg {
  final String testUrl;
  final bool skipCertVerify;
  final int delayTestTimeout;

  const CoreOptionsArg({
    required this.testUrl,
    this.skipCertVerify = false,
    this.delayTestTimeout = 0,
  });

  JsonMap toJson() => {
    'testUrl': testUrl,
    'skipCertVerify': skipCertVerify,
    'delayTestTimeout': delayTestTimeout,
  };
}

final class TunPatchArg {
  final bool enable;
  final String? device;
  final bool? autoRoute;

  const TunPatchArg({required this.enable, this.device, this.autoRoute});

  JsonMap toJson() => {
    'enable': enable,
    'device': ?device,
    'autoRoute': ?autoRoute,
  };
}

final class HostSettings {
  final String hostCredential;

  const HostSettings({required this.hostCredential});

  JsonMap toJson() => {'hostCredential': hostCredential};
}

/// A field left null keeps the value in force.
final class ConfigPatch {
  final TunPatchArg? tun;
  final int? mixedPort;
  final bool? allowLan;
  final String? mode;
  final LogLevel? logLevel;
  final HostSettings? host;
  final CoreOptionsArg? options;

  const ConfigPatch({
    this.tun,
    this.mixedPort,
    this.allowLan,
    this.mode,
    this.logLevel,
    this.host,
    this.options,
  });

  JsonMap toJson() => {
    'tun': ?tun?.toJson(),
    'mixedPort': ?mixedPort,
    'allowLan': ?allowLan,
    'mode': ?mode,
    'logLevel': ?logLevel?.name,
    ...?host?.toJson(),
    'options': ?options?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is ConfigPatch &&
      const DeepCollectionEquality().equals(toJson(), other.toJson());

  @override
  int get hashCode => const DeepCollectionEquality().hash(toJson());
}

sealed class ConnectionUpdate {
  const ConnectionUpdate();
}

/// The whole set, on subscribing and after a resync.
final class ConnectionsReset extends ConnectionUpdate {
  final ConnectionSnapshot snapshot;

  const ConnectionsReset(this.snapshot);
}

final class ConnectionsChanged extends ConnectionUpdate {
  final ConnectionDelta delta;

  const ConnectionsChanged(this.delta);
}

sealed class ProxyUpdate {
  const ProxyUpdate();
}

/// The whole listing, on subscribing and after a resync. One from the Core
/// decodes when [groups] is first read, which is left to the proxy worker.
abstract base class ProxiesReset extends ProxyUpdate {
  const ProxiesReset();

  ProxyGroupsDto get groups;
}

final class ProxiesChanged extends ProxyUpdate {
  final ProxyDelta delta;

  const ProxiesChanged(this.delta);
}

typedef SelectResult = ({bool changed, int seq});

/// The Core as the app sees it: typed methods and streams, no transport.
/// A method answers its result or throws a `CoreMethodException` for what the
/// Core reports or a Core out of reach, and a `TimeoutException` for no answer
/// (the call is cancelled in the Core first). A stream is subscribed when
/// listened to and unsubscribed when cancelled; pausing it withholds credit, so
/// the Core stops producing for it.
abstract interface class CoreApi {
  Future<void> init({required String home, int? sdkInt});

  Future<CoreStats> stats({StatsView? view});

  Future<CapabilitiesInfo> capabilities();

  Future<List<WarningInfo>> lastWarnings();

  Future<void> debugCrash();

  Future<EngineStatus> engineStatus();

  Stream<EngineStatus> watchEngineStatus();

  /// The last [watchTailnets] reported for [endpoint], whose traffic
  /// counters move without a new event.
  Future<MeshStatus> tailnetStatus(String endpoint);

  /// Each tailscale endpoint of the running config.
  Stream<List<MeshStatus>> watchTailnets();

  /// A peer's stable id, or empty for none.
  Future<void> setExitNode(String endpoint, String peer);

  Future<void> logoutTailnet(String endpoint);

  Future<MeshPingResult> pingPeer(
    String endpoint,
    String addr, {
    required Duration timeout,
  });

  Future<void> startEngine();

  Future<void> stopEngine();

  /// A null [profilePath] applies the config.json already in the home directory.
  /// A null [host] keeps the host settings in force.
  /// With [generation], the apply is for that connection only.
  Future<List<WarningInfo>> applyConfig({
    String? profilePath,
    Map<String, String> selection = const {},
    required CoreOptionsArg options,
    JsonMap? host,
    int? generation,
  });

  /// Answers the `seq` of the change it made, or of the last change when it
  /// made none. With [generation], the patch is for that connection only.
  Future<int> patchConfig(ConfigPatch patch, {int? generation});

  Future<GeneralStateDto> general();

  Future<List<IssueInfo>> validateConfig(String profilePath);

  Stream<ProxyUpdate> watchProxies();

  Future<SelectResult> selectProxy(String group, String proxy);

  Future<JsonMap?> proxyDefinition(String name);

  Future<DelayResult> testDelay(
    String proxy, {
    String? url,
    int? timeout,
    Future<void>? abort,
  });

  Stream<TrafficSample> watchTraffic({
    int? intervalMs,
    bool onlyProxy = false,
    bool changesOnly = false,
  });

  Future<void> resetTraffic();

  /// The traffic counted and not yet acked, the empty batch when there is none.
  /// A batch comes again until acked, and the first call starts the recording.
  /// It asks the session that is ready as it is called, and fails when there is
  /// none, rather than waiting for the next: what that session counts is for the
  /// settings of its time.
  Future<UsageBatch> takeUsage();

  /// The session [takeUsage] would ask, null while none is ready.
  int? get readySession;

  Future<void> ackUsage(int id);

  Future<void> stopUsage();

  /// Rebuilds the applied config with what the app injects now.
  Future<void> reinject();

  Stream<ConnectionUpdate> watchConnections({
    int? maxBatchMs,
    bool counters = true,
  });

  Future<void> closeConnections({List<int>? ids});

  Future<void> resetNetwork();

  Future<void> updateNetwork({
    List<String>? dnsServers,
    bool interfaceChanged = false,
  });

  Future<void> clearDnsCache();

  Stream<List<LogEntry>> watchLogs({LogLevel level = LogLevel.debug});

  Stream<RouteStampDto> watchRoute();

  Stream<List<CoreEventDto>> watchEvents({
    bool delays = false,
    bool state = false,
  });

  Future<OutboundIp> outboundIp(
    String proxy,
    List<String> urls, {
    required int timeout,
    Duration? guard,
  });

  Future<List<ServiceItem>> checkServices(
    String proxy,
    List<String> names, {
    required int timeout,
    Duration? guard,
  });
}
