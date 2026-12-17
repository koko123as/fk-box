import 'dart:async';
import 'dart:math';

import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/service_probe.dart' show acceptIpInfoBody;
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/clash_config.dart' show defaultMixedPort;

import 'clash_api.dart';
import 'clash_mapping.dart';
import 'config.dart';
import 'probe.dart';
import 'run_feed.dart';
import 'tailscale.dart';
import 'usage_meter.dart';

typedef SingBoxClashApiFactory =
    SingBoxClashApi Function(String controller, String secret);

SingBoxClashApi _clashApiOf(String controller, String secret) =>
    SingBoxClashApi(controller: controller, secret: secret);

/// The longest single delay test sing-box takes: it reads `timeout` as int16.
const singBoxMaxDelayTimeout = 32767;

const _defaultDelayTimeout = 5000;

CoreMethodException _unsupported(String what) =>
    CoreMethodException(code: 'unsupported', message: 'sing-box 内核不支持$what');

const _notRunning = CoreMethodException(
  code: 'core_unavailable',
  message: 'sing-box 未运行',
);

final class _Running {
  final SingBoxConfig config;
  final SingBoxClashApi clash;
  final Map<String, JsonMap> outbounds;
  final Map<String, String> testUrls;
  final int? mixedPort;

  factory _Running(SingBoxConfig config, SingBoxClashApi clash) {
    final json = decodeSingBoxConfig(config.json);
    final outbounds = outboundsOf(json);
    return _Running._(
      config,
      clash,
      outbounds,
      testUrlsOf(outbounds),
      mixedPortOf(json),
    );
  }

  _Running._(
    this.config,
    this.clash,
    this.outbounds,
    this.testUrls,
    this.mixedPort,
  );
}

/// What runs sing-box for [SingBoxCoreApi]: the Clash API reaches a running
/// sing-box, while starting it, giving it a profile and checking a profile go
/// through the Android bridge or the desktop runner.
abstract interface class SingBoxEngineHost {
  Future<void> startEngine();

  Future<void> stopEngine();

  /// Null [profilePath] is the config file the app writes for a run.
  Future<void> applyProfile(String? profilePath);

  Future<List<IssueInfo>> validateProfile(String profilePath);

  /// Builds the applied profile again with the current [SingBoxCoreApi.localInbounds]
  /// and runs it if that changed the config.
  Future<void> reinject();
}

final class _ProxiesListing extends ProxiesReset {
  @override
  final ProxyGroupsDto groups;

  const _ProxiesListing(this.groups);
}

/// [CoreApi] over sing-box's Clash API. It reaches sing-box once [attach]
/// hands it the controller and secret the config pipeline injected; until
/// then, and after [detach], a call fails as a Core out of reach and a feed
/// stays idle. What sing-box does not offer fails with `unsupported`.
final class SingBoxCoreApi implements CoreApi {
  final SingBoxClashApiFactory _clashApiFactory;

  /// How often the proxy listing is read again: sing-box pushes no change,
  /// and a urltest group moves on its own.
  final Duration proxyPollInterval;

  final _engine = StreamController<EngineStatus>.broadcast();
  final _proxiesChanged = StreamController<void>.broadcast();
  final _ids = ConnectionIds();
  final _routeMoved = StreamController<void>.broadcast();
  final ProbeFetch _fetch;
  final bool Function(String url, String body) _acceptIp;
  _Running? _running;
  int _epoch = 0;
  int _routeVersion = 0;
  String? _routeKey;

  /// Set by the backend that runs sing-box; with none, what needs it fails as
  /// unsupported.
  SingBoxEngineHost? host;

  /// libbox's CommandClient on Android; with none, Tailscale is unsupported.
  SingBoxTailnetHost? tailnet;
  List<MeshStatus> _tailnets = const [];
  int _seq = 0;
  int? _mixedPort;
  bool _localTun = false;
  ({int up, int down}) _trafficBase = (up: 0, down: 0);
  var _usage = ConnectionUsageMeter();
  var _usageBatch = 0;
  List<UsageEntry> _usageOwed = const [];

  SingBoxCoreApi({
    SingBoxClashApiFactory? clashApi,
    this.proxyPollInterval = const Duration(seconds: 5),
    ProbeFetch fetch = fetchProbe,
    bool Function(String url, String body) acceptIp = acceptIpInfoBody,
  }) : _clashApiFactory = clashApi ?? _clashApiOf,
       _fetch = fetch,
       _acceptIp = acceptIp;

  /// The `clash_mode` values the running config's rules match, which are the
  /// modes [patchConfig] can switch between.
  List<String> get modes => _running?.config.clashModes ?? const [];

  bool get isAttached => _running != null;

  /// The TUN and mixed port the last patch asked for, which a desktop build
  /// adds to the profile.
  SingBoxLocalInbounds get localInbounds =>
      (tun: _localTun, mixedPort: _mixedPort ?? defaultMixedPort);

  void attach(SingBoxConfig config) {
    _running?.clash.close();
    _running = _Running(
      config,
      _clashApiFactory(config.clashApiController, config.clashApiSecret),
    );
    _trafficBase = (up: 0, down: 0);
    _moveEpoch();
    _engine.add(_status);
    _proxiesChanged.add(null);
  }

  void detach() {
    _running?.clash.close();
    _running = null;
    _tailnets = const [];
    _moveEpoch();
    _engine.add(_status);
    _proxiesChanged.add(null);
  }

  Future<void> dispose() async {
    detach();
    await _engine.close();
    await _proxiesChanged.close();
    await _routeMoved.close();
  }

  RouteStampDto get _stamp => RouteStampDto(
    epoch: _epoch,
    version: _routeVersion,
    running: _running != null,
  );

  void _moveEpoch() {
    _epoch++;
    _routeKey = null;
    _routeMoved.add(null);
  }

  void _moveRoute() {
    _routeVersion++;
    _routeKey = null;
    _routeMoved.add(null);
  }

  SingBoxClashApi get _clash => _running?.clash ?? (throw _notRunning);

  Stream<T> _whileRunning<T>(
    Stream<T> Function(SingBoxClashApi clash) open, {
    T Function()? stopped,
  }) => followRuns(
    changes: _engine.stream,
    current: () => _running?.clash,
    open: open,
    stopped: stopped,
  );

  EngineStatus get _status => EngineStatus(
    state: _running == null ? EngineState.created : EngineState.running,
    kind: 'sing-box',
  );

  @override
  Future<void> init({required String home, int? sdkInt}) async {}

  /// The Go runtime returns memory on its own.
  @override
  Future<void> releaseMemory() async {}

  @override
  Future<CoreStats> stats({StatsView? view}) async {
    final snapshot = await _clash.connections();
    final open = snapshot['connections'] as List? ?? const [];
    return CoreStats(
      rss: snapshot['memory'] as int? ?? 0,
      connections: open.length,
    );
  }

  @override
  Future<CapabilitiesInfo> capabilities() async => CapabilitiesInfo(
    implementation: 'sing-box',
    version: await _clash.version(),
    proxyTypes: const [],
    transports: const [],
    ruleTypes: const [],
    ssPlugins: const [],
    congestionControllers: const [],
    features: const Features(),
  );

  @override
  Future<List<WarningInfo>> lastWarnings() async => const [];

  @override
  Future<void> debugCrash() async => throw _unsupported('调试崩溃');

  @override
  Future<EngineStatus> engineStatus() async => _status;

  @override
  Stream<EngineStatus> watchEngineStatus() async* {
    yield _status;
    yield* _engine.stream;
  }

  @override
  Future<MeshStatus> tailnetStatus(String endpoint) async {
    _tailnetHost('Tailscale 状态');
    return _tailnets.where((s) => s.endpoint == endpoint).firstOrNull ??
        (throw _notRunning);
  }

  @override
  Stream<List<MeshStatus>> watchTailnets() {
    final host = tailnet;
    if (host == null) return Stream.error(_unsupported('Tailscale 状态'));
    return host.watch().map((statuses) => _tailnets = statuses);
  }

  @override
  Future<void> setExitNode(String endpoint, String peer) async =>
      _tailnetHost('Tailscale 出口节点').setExitNode(endpoint, peer);

  @override
  Future<void> logoutTailnet(String endpoint) async =>
      _tailnetHost('Tailscale 登出').logout(endpoint);

  @override
  Future<MeshPingResult> pingPeer(
    String endpoint,
    String addr, {
    required Duration timeout,
  }) async => _tailnetHost('Tailscale ping').ping(endpoint, addr, timeout);

  SingBoxTailnetHost _tailnetHost(String what) =>
      tailnet ?? (throw _unsupported(what));

  /// sing-box runs through the Android bridge or the desktop runner.
  @override
  Future<void> startEngine() async {
    await _host('启动').startEngine();
  }

  @override
  Future<void> stopEngine() async {
    await _host('停止').stopEngine();
  }

  SingBoxEngineHost _host(String what) =>
      host ?? (throw _unsupported('经 Clash API $what'));

  @override
  Future<List<WarningInfo>> applyConfig({
    String? profilePath,
    JsonMap? overlay,
    Map<String, String> selection = const {},
    required CoreOptionsArg options,
    JsonMap? host,
    int? generation,
  }) async {
    await _host('应用配置').applyProfile(profilePath);
    _moveRoute();
    return const [];
  }

  /// Only the mode changes live, and only to a `clash_mode` the config's
  /// rules match; the rest takes a new config and a reload.
  @override
  Future<int> patchConfig(ConfigPatch patch, {int? generation}) async {
    final local = localInbounds;
    _mixedPort = patch.mixedPort ?? _mixedPort;
    _localTun = patch.tun?.enable ?? _localTun;
    if (localInbounds != local) await host?.reinject();
    final clash = _clash;
    final mode = patch.mode;
    if (mode != null && modes.isNotEmpty) {
      final target = clashModeOf(mode, modes);
      if (target == null) {
        throw CoreMethodException(
          code: 'invalid_params',
          message: '当前 sing-box 配置没有 $mode 模式（clash_mode）',
        );
      }
      final current = (await clash.configs())['mode'] as String? ?? '';
      if (current != target) {
        await clash.setMode(target);
        _moveRoute();
        return ++_seq;
      }
    }
    return _seq;
  }

  @override
  Future<GeneralStateDto> general() async {
    final clash = _clash;
    final mixedPort = _running?.mixedPort ?? _mixedPort;
    if (mixedPort == null) {
      throw const CoreMethodException(
        code: 'conflict',
        message: 'sing-box 配置没有 mixed 入站',
      );
    }
    final configs = await clash.configs();
    final proxies = await clash.proxies();
    final mode = (configs['mode'] as String? ?? '').toLowerCase();
    final known = Mode.values.asNameMap().containsKey(mode);
    return GeneralStateDto(
      seq: _seq,
      general: GeneralSettings(
        mode: known ? mode : Mode.rule.name,
        logLevel: logLevelNameOf(configs['log-level'] as String? ?? ''),
        mixedPort: mixedPort,
      ),
      selections: selectionsOf(proxies),
    );
  }

  @override
  Future<List<IssueInfo>> validateConfig(String profilePath) async =>
      _host('校验配置').validateProfile(profilePath);

  /// sing-box keeps nothing per profile beyond its cache file.
  @override
  Future<void> clearEffect(int profileId) async {}

  Future<ProxyGroupsDto> _listing() async {
    final running = _running ?? (throw _notRunning);
    return proxyGroupsOf(
      await running.clash.proxies(),
      testUrls: running.testUrls,
    );
  }

  /// The listing whole on listening, then again each time it differs, read
  /// after a pick, a delay test, an attach and every [proxyPollInterval]. It
  /// is empty while sing-box is stopped.
  @override
  Stream<ProxyUpdate> watchProxies() {
    late final StreamController<ProxyUpdate> controller;
    StreamSubscription<void>? changes;
    Timer? timer;
    String? last;
    var reading = false;

    Future<void> read() async {
      if (reading) return;
      reading = true;
      try {
        final groups = _running == null
            ? const ProxyGroupsDto()
            : await _listing();
        final key = _listingKey(groups);
        if (key != last && !controller.isClosed) {
          last = key;
          controller.add(_ProxiesListing(groups));
        }
      } on CoreMethodException catch (error) {
        if (!controller.isClosed) controller.addError(error);
      } finally {
        reading = false;
      }
    }

    controller = StreamController<ProxyUpdate>(
      onListen: () {
        changes = _proxiesChanged.stream.listen((_) => read());
        timer = Timer.periodic(proxyPollInterval, (_) => read());
        unawaited(read());
      },
      onCancel: () async {
        timer?.cancel();
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Future<SelectResult> selectProxy(String group, String proxy) async {
    final clash = _clash;
    final before = await clash.proxies();
    await clash.select(group, proxy);
    _proxiesChanged.add(null);
    final changed = before[group]?['now'] != proxy;
    if (changed) _moveRoute();
    return (changed: changed, seq: changed ? ++_seq : _seq);
  }

  /// The outbound or endpoint as the running config writes it.
  @override
  Future<JsonMap?> proxyDefinition(String name) async {
    final running = _running ?? (throw _notRunning);
    return running.outbounds[name];
  }

  @override
  Future<DelayResult> testDelay(
    String proxy, {
    String? url,
    int? timeout,
    Future<void>? abort,
  }) async {
    final clash = _clash;
    final target = url == null || url.startsWith('http://')
        ? singBoxDefaultTestUrl
        : url;
    final requested = timeout ?? _defaultDelayTimeout;
    final limit = min(max(requested, 1), singBoxMaxDelayTimeout);
    try {
      final delay = await clash.delay(
        proxy,
        url: target,
        timeout: limit,
        abort: abort,
      );
      return DelayResult(name: proxy, url: target, value: delay);
    } on CoreMethodException catch (error) {
      if (error.code == 'timeout') {
        return DelayResult(name: proxy, url: target, value: -1);
      }
      if (error.code == 'unavailable') {
        return DelayResult(name: proxy, url: target, value: -2);
      }
      rethrow;
    } finally {
      _proxiesChanged.add(null);
    }
  }

  /// Each member of [group] that answered, by name. A urltest group tests with
  /// its own URL and moves to the fastest; a selector keeps its pick.
  Future<Map<String, int>> testGroupDelay(
    String group, {
    String? url,
    int? timeout,
  }) async {
    final clash = _clash;
    try {
      final delays = await clash.groupDelay(
        group,
        url: url,
        timeout: timeout ?? _defaultDelayTimeout,
      );
      return delays;
    } finally {
      _proxiesChanged.add(null);
    }
  }

  /// One sample a second, as sing-box sends them, while it runs; totals count
  /// from the last [resetTraffic]. [intervalMs] and [onlyProxy] are not
  /// sing-box's to honor.
  @override
  Stream<TrafficSample> watchTraffic({
    int? intervalMs,
    bool onlyProxy = false,
    bool changesOnly = false,
  }) => _whileRunning((clash) => _traffic(clash, changesOnly: changesOnly));

  Stream<TrafficSample> _traffic(
    SingBoxClashApi clash, {
    required bool changesOnly,
  }) async* {
    final totals = await clash.connections();
    var totalUp = (totals['uploadTotal'] as int? ?? 0) - _trafficBase.up;
    var totalDown = (totals['downloadTotal'] as int? ?? 0) - _trafficBase.down;
    TrafficSample? last;
    await for (final value in clash.watch(['traffic'])) {
      final sample = clashObject(value);
      final up = sample['up'] as int? ?? 0;
      final down = sample['down'] as int? ?? 0;
      totalUp += up;
      totalDown += down;
      final next = TrafficSample(
        up: up,
        down: down,
        totalUp: totalUp,
        totalDown: totalDown,
      );
      if (changesOnly && last != null && last.up == up && last.down == down) {
        continue;
      }
      last = next;
      yield next;
    }
  }

  @override
  Future<void> resetTraffic() async {
    final totals = await _clash.connections();
    _trafficBase = (
      up: totals['uploadTotal'] as int? ?? 0,
      down: totals['downloadTotal'] as int? ?? 0,
    );
  }

  @override
  Future<UsageBatch> takeUsage() async {
    final now = DateTime.now();
    final moved = _usage.take(await _clash.connections(), now);
    if (moved.isEmpty && _usageOwed.isEmpty) return const UsageBatch();
    _usageOwed = [..._usageOwed, ...moved];
    _usageBatch = max(_usageBatch + 1, now.millisecondsSinceEpoch);
    return UsageBatch(id: _usageBatch, entries: _usageOwed);
  }

  @override
  int? get readySession => null;

  @override
  Future<void> ackUsage(int id) async {
    if (id == _usageBatch) _usageOwed = const [];
  }

  /// A recording opened again counts from the connections open then.
  @override
  Future<void> stopUsage() async {
    _usage = ConnectionUsageMeter();
    _usageOwed = const [];
  }

  /// The whole set as each run starts, then what changed every [maxBatchMs],
  /// which sing-box takes as its interval (a second by default). A stop
  /// empties the set.
  @override
  Stream<ConnectionUpdate> watchConnections({
    int? maxBatchMs,
    bool counters = true,
  }) => _whileRunning(
    (clash) => _connections(clash, maxBatchMs: maxBatchMs, counters: counters),
    stopped: () => const ConnectionsReset(ConnectionSnapshot([])),
  );

  Stream<ConnectionUpdate> _connections(
    SingBoxClashApi clash, {
    required int? maxBatchMs,
    required bool counters,
  }) async* {
    final diff = ConnectionDiff(_ids, counters: counters);
    final interval = (maxBatchMs ?? 0) > 0 ? '$maxBatchMs' : null;
    final query = {'interval': ?interval};
    await for (final value in clash.watch(['connections'], query: query)) {
      if (diff.next(clashObject(value)) case final update?) yield update;
    }
  }

  /// Closing all also resets sing-box's network, as its Clash API does.
  @override
  Future<void> closeConnections({List<int>? ids}) async {
    final clash = _clash;
    if (ids == null) {
      await clash.closeAllConnections();
      return;
    }
    for (final id in ids) {
      if (_ids.uuidOf(id) case final uuid?) await clash.closeConnection(uuid);
    }
  }

  /// A selector with `interrupt_exist_connections` drops what a pick leaves.
  @override
  Future<void> resetNetwork() async {}

  /// libbox watches the default interface itself.
  @override
  Future<void> updateNetwork({
    List<String>? dnsServers,
    bool interfaceChanged = false,
  }) async {}

  @override
  Future<void> clearDnsCache() => _clash.flushDnsCache();

  /// Drops every fake-ip mapping; [clearDnsCache] keeps them.
  Future<void> flushFakeIp() => _clash.flushFakeIp();

  /// sing-box sends only what its config's `log.level` lets through, and
  /// nothing while it is stopped.
  @override
  Stream<List<LogEntry>> watchLogs({LogLevel level = LogLevel.debug}) {
    if (level == LogLevel.silent) return const Stream.empty();
    return _whileRunning((clash) => _logs(clash, level));
  }

  Stream<List<LogEntry>> _logs(SingBoxClashApi clash, LogLevel level) async* {
    final query = {'level': clashLogLevelOf(level)};
    await for (final value in clash.watch(['logs'], query: query)) {
      final time = DateTime.now().millisecondsSinceEpoch;
      yield [logEntryOf(clashObject(value), time: time)];
    }
  }

  /// The Go heap sing-box holds in bytes, a sample a second while it runs.
  /// sing-box always sends 0 first, which is left out.
  Stream<int> watchMemory() => _whileRunning(_memory);

  Stream<int> _memory(SingBoxClashApi clash) async* {
    var first = true;
    await for (final value in clash.watch(['memory'])) {
      final inuse = clashObject(value)['inuse'] as int? ?? 0;
      if (first && inuse == 0) {
        first = false;
        continue;
      }
      first = false;
      yield inuse;
    }
  }

  Future<String> version() => _clash.version();

  /// Attach and detach move the epoch; a pick, mode switch, reload or a group
  /// moving on its own moves the version.
  @override
  Stream<RouteStampDto> watchRoute() {
    late final StreamController<RouteStampDto> controller;
    StreamSubscription<void>? moves;
    Timer? timer;
    void emit() {
      if (!controller.isClosed) controller.add(_stamp);
    }

    controller = StreamController<RouteStampDto>(
      onListen: () {
        moves = _routeMoved.stream.listen((_) => emit());
        timer = Timer.periodic(proxyPollInterval, (_) => _readRoute());
        emit();
        unawaited(_readRoute());
      },
      onCancel: () async {
        timer?.cancel();
        await moves?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  Future<void> _readRoute() async {
    final running = _running;
    if (running == null) return;
    try {
      final key = routeKeyOf(await running.clash.proxies());
      if (!identical(running, _running)) return;
      final last = _routeKey;
      _routeKey = key;
      if (last != null && last != key) {
        _routeVersion++;
        _routeMoved.add(null);
      }
    } on CoreMethodException {
      return;
    }
  }

  @override
  Stream<List<CoreEventDto>> watchEvents({
    bool delays = false,
    bool state = false,
  }) => _silent();

  /// sing-box cannot pin one request to a node: only the routed lookup (an
  /// empty [proxy]) and DIRECT are answered.
  @override
  Future<OutboundIp> outboundIp(
    String proxy,
    List<String> urls, {
    required int timeout,
    Duration? guard,
  }) async {
    final route = _probeRoute(proxy);
    if (route == null) {
      return OutboundIp(
        url: '',
        body: '',
        delay: 0,
        chains: const [],
        error: 'unsupported',
        stamp: _stamp,
      );
    }
    return probeOutboundIp(
      route,
      urls,
      timeout: Duration(milliseconds: timeout),
      accept: _acceptIp,
    );
  }

  @override
  Future<List<ServiceItem>> checkServices(
    String proxy,
    List<String> names, {
    required int timeout,
    Duration? guard,
  }) async {
    final route = _probeRoute(proxy) ?? (throw _unsupported('按节点检测服务'));
    return probeServices(
      route,
      names,
      timeout: Duration(milliseconds: timeout),
    );
  }

  ProbeRoute? _probeRoute(String proxy) {
    final running = _running ?? (throw _notRunning);
    final direct = proxy == 'DIRECT';
    if (proxy.isNotEmpty && !direct) return null;
    return ProbeRoute(
      fetch: _fetch,
      proxyPort: direct ? null : running.mixedPort,
      stamp: _stamp,
      chainsOf: direct
          ? null
          : (host) => connectionChainsTo(running.clash.connections, host),
    );
  }
}

/// A stream for what sing-box never reports: it stays open and quiet.
Stream<T> _silent<T>() => Stream<T>.multi((_) {});

String _listingKey(ProxyGroupsDto groups) => [
  for (final group in groups.groups)
    [group.name, group.type, '${group.now}', ...?group.all].join('\u0001'),
  for (final node in groups.nodes) '${node.name}\u0001${node.type}',
].join('\u0000');

/// The one sing-box Clash API client the app reaches sing-box through.
final singBoxCoreApi = SingBoxCoreApi();
