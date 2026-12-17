import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart' as models;
import 'package:mew_box/models/models.dart'
    show
        ConfigWarning,
        ConfigWarningLevel,
        ConnectionEnd,
        ConnectionFailure,
        ConnectionTiming,
        CoreCapabilities,
        CoreMemoryStats,
        Delay,
        DnsQuery,
        ExternalProvider,
        Group,
        Log,
        Metadata,
        Proxy,
        SubscriptionInfo,
        TrackerInfo,
        Traffic;
import 'package:freezed_annotation/freezed_annotation.dart'
    show EqualUnmodifiableListView;

import 'core_api.dart';
import 'dto.dart';

Traffic trafficOf(int up, int down) => Traffic(up: up, down: down);

Delay delayOf(DelayResult result) =>
    Delay(name: result.name, url: result.url, value: result.value);

ConfigWarning warningOf(WarningInfo warning) => ConfigWarning(
  level: warning.level == 'warning'
      ? ConfigWarningLevel.warning
      : ConfigWarningLevel.info,
  path: warning.path,
  message: warning.message,
  code: warning.code,
  key: warning.key,
  subject: warning.subject,
);

CoreCapabilities capabilitiesOf(CapabilitiesInfo info) => CoreCapabilities(
  implementation: info.implementation,
  version: info.version,
  proxyTypes: info.proxyTypes.toSet(),
  transports: info.transports.toSet(),
  ruleTypes: info.ruleTypes.toSet(),
  ssPlugins: info.ssPlugins.toSet(),
  congestionControllers: info.congestionControllers.toSet(),
);

CoreMemoryStats memoryOf(CoreStats stats) =>
    CoreMemoryStats(rss: stats.rss, connections: stats.connections);

Log logOf(LogEntry entry) => Log(
  logLevel: LogLevel.values.firstWhere(
    (level) => level.name == entry.level,
    orElse: () => LogLevel.info,
  ),
  payload: entry.text,
  dateTime: DateTime.fromMillisecondsSinceEpoch(entry.time).showFull,
);

DnsQuery dnsQueryOf(DnsEntry entry) => DnsQuery(
  id: entry.id,
  domain: entry.domain,
  type: entry.type,
  initiator: DnsQueryInitiator.values
      .where((value) => value.name == entry.initiator)
      .firstOrNull,
  upstream: entry.upstream,
  cached: entry.cached,
  answers: entry.answers,
  rcode: entry.rcode,
  error: entry.error,
  delay: entry.delay,
  time: DateTime.fromMillisecondsSinceEpoch(entry.time),
);

String _dnsModeName(DnsMode mode) => switch (mode) {
  DnsMode.fakeIp => 'fake-ip',
  DnsMode.redirHost => 'redir-host',
  _ => mode.name,
};

DnsMode? _dnsModeOf(String? name) =>
    DnsMode.values.where((mode) => _dnsModeName(mode) == name).firstOrNull;

TrackerInfo trackerOf(ConnectionInfo info) => TrackerInfo(
  id: info.id,
  upload: info.upload,
  download: info.download,
  start: DateTime.fromMillisecondsSinceEpoch(info.start),
  metadata: Metadata(
    uid: info.uid ?? 0,
    network: info.network,
    sourceIP: info.sourceIp,
    sourcePort: '${info.sourcePort}',
    destinationIP: info.destinationIp ?? '',
    destinationPort: '${info.destinationPort}',
    host: info.host ?? '',
    dnsMode: _dnsModeOf(info.dnsMode),
    process: info.process ?? '',
    processPath: info.processPath ?? '',
    remoteDestination: info.remoteDestination ?? '',
    sourceGeoIP: info.sourceGeoIp ?? const [],
    destinationGeoIP: info.destinationGeoIp ?? const [],
    destinationIPASN: info.destinationAsn ?? '',
    sourceIPASN: info.sourceAsn ?? '',
    specialRules: info.specialRules ?? '',
    specialProxy: info.specialProxy ?? '',
  ),
  chains: info.chains,
  rule: info.rule,
  rulePayload: info.rulePayload,
  ruleIndex: info.ruleIndex,
  dnsQueries: info.dnsQueries,
  failure: switch (info.failure) {
    final failure? => ConnectionFailure(
      kind:
          ConnectionFailureKind.values.asNameMap()[failure.kind] ??
          ConnectionFailureKind.other,
      message: failure.message,
    ),
    null => null,
  },
  timing: switch (info.timing) {
    final timing? => ConnectionTiming(
      accepted: DateTime.fromMillisecondsSinceEpoch(timing.accepted),
      dnsStart: timing.dnsStart,
      dnsEnd: timing.dnsEnd,
      routed: timing.routed,
      dialStart: timing.dialStart,
      connected: timing.connected,
      tls: timing.tls,
      dialEnd: timing.dialEnd,
      decrypted: timing.decrypted,
    ),
    null => null,
  },
);

ConnectionEnd connectionEndOf(ConnectionEndDto end) => ConnectionEnd(
  reason:
      ConnectionEndReason.values.asNameMap()[end.reason] ??
      ConnectionEndReason.error,
  endedAt: DateTime.fromMillisecondsSinceEpoch(end.endedAt),
  message: end.message,
);

ExternalProvider providerOf(ProviderInfo info) => ExternalProvider(
  name: info.name,
  type: info.type == ProviderKindDto.rule ? 'Rule' : 'Proxy',
  path: info.path,
  count: info.count,
  subscriptionInfo: switch (info.subscriptionInfo) {
    final subscription? => SubscriptionInfo(
      upload: subscription.upload,
      download: subscription.download,
      total: subscription.total,
      expire: subscription.expire,
    ),
    null => null,
  },
  vehicleType: info.vehicleType,
  updateAt: DateTime.fromMillisecondsSinceEpoch(info.updatedAt ?? 0),
);

models.RouteSnapshot routeSnapshotOf(RouteStampDto stamp) =>
    models.RouteSnapshot(
      coreEpoch: stamp.epoch,
      routeVersion: stamp.version,
      running: stamp.running,
    );

models.OutboundIpResult outboundIpResultOf(OutboundIp result) =>
    models.OutboundIpResult(
      url: result.url,
      body: result.body,
      delay: result.delay,
      chains: result.chains,
      error: result.error,
      coreEpoch: result.stamp.epoch,
      routeVersion: result.stamp.version,
    );

models.ServiceCheckItem serviceCheckItemOf(ServiceItem item) =>
    models.ServiceCheckItem(
      name: item.name,
      status: item.status,
      region: item.region,
      ip: item.ip,
      delay: item.delay,
      chains: item.chains,
      checkedAt: item.checkedAt,
      coreEpoch: item.stamp.epoch,
      routeVersion: item.stamp.version,
    );

CoreOptionsArg coreOptionsArgOf(models.CoreOptions options) => CoreOptionsArg(
  testUrl: options.testUrl,
  skipCertVerify: options.skipCertVerify,
  delayTestTimeout: options.delayTestTimeout,
);

models.PatchClashConfig effectiveConfigOf(
  models.PatchClashConfig config, {
  required bool tunAllowed,
  required bool safeMode,
}) => config.copyWith(
  tun: config.tun.copyWith(
    enable: config.tun.enable && tunAllowed && !safeMode,
  ),
);

/// The live patch of [config], which [effectiveConfigOf] made.
ConfigPatch configPatchOf(
  models.PatchClashConfig config, {
  required String hostCredential,
  required models.CoreOptions options,
}) => ConfigPatch(
  tun: TunPatchArg(enable: config.tun.enable, device: appName, autoRoute: true),
  mixedPort: config.mixedPort,
  mode: config.mode.name,
  logLevel: config.logLevel,
  host: HostSettings(hostCredential: hostCredential),
  geoAutoUpdate: config.geoAutoUpdate,
  geoUpdateInterval: config.geoUpdateInterval,
  geoxUrl: config.geoXUrl.raw,
  options: coreOptionsArgOf(options),
);

Group? groupOf(GroupInfo info, Proxy? Function(String name) memberOf) {
  final GroupType type;
  try {
    type = GroupType.parse(info.type);
  } on UnimplementedError {
    return null;
  }
  return Group(
    type: type,
    all: EqualUnmodifiableListView<Proxy>([
      for (final name in info.all ?? const <String>[]) ?memberOf(name),
    ]),
    now: info.now,
    hidden: info.hidden,
    testUrl: info.testUrl.isEmpty ? null : info.testUrl,
    icon: info.icon,
    name: info.name,
  );
}
