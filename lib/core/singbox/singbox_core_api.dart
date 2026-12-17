import 'dart:async';
import 'dart:math';

import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/service_probe.dart'
    show acceptIpInfoBody, probeErrorUnsupported;
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/clash_config.dart'
    show defaultMixedPort, isUsableMixedPort;

import 'clash_api.dart';
import 'clash_mapping.dart';
import 'config.dart';
import 'probe.dart';
import 'run_feed.dart';
import 'tailscale.dart';
import 'usage_meter.dart';

part 'proxy_listing.dart';

typedef SingBoxClashApiFactory =
    SingBoxClashApi Function(String controller, String secret);

SingBoxClashApi _clashApiOf(String controller, String secret) =>
    SingBoxClashApi(controller: controller, secret: secret);

/// The longest single delay test sing-box takes: it reads `timeout` as int16.
const singBoxMaxDelayTimeout = 32767;

const _defaultDelayTimeout = 5000;

CoreMethodException _unsupported(String what) =>
    CoreMethodException(code: 'unsupported', message: 'sing-box cannot $what');

const _notRunning = CoreMethodException(
  code: 'core_unavailable',
  message: 'sing-box is not running',
);

final class _Running {
  final SingBoxConfig config;
  final SingBoxClashApi clash;
  final Map<String, JsonMap> outbounds;
  final Map<String, String> testUrls;
  final int? mixedPort;
  final bool proxyInbound;

  factory _Running(SingBoxConfig config, SingBoxClashApi clash) {
    final json = decodeSingBoxConfig(config.json);
    final outbounds = outboundsOf(json);
    return _Running._(
      config,
      clash,
      outbounds,
      testUrlsOf(outbounds),
      mixedPortOf(json),
      hasProxyInbound(json),
    );
  }

  _Running._(
    this.config,
    this.clash,
    this.outbounds,
    this.testUrls,
    this.mixedPort,
    this.proxyInbound,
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
  final _listings = StreamController<ProxyGroupsDto>.broadcast();
  final _delays = StreamController<List<CoreEventDto>>.broadcast();
  final _ids = ConnectionIds();
  final _routeMoved = StreamController<void>.broadcast();
  final ProbeFetch _fetch;
  final bool Function(String url, String body) _acceptIp;
  _Running? _running;
  int _epoch = 0;
  int _routeVersion = 0;
  String? _routeKey;
  Future<void> _settled = Future<void>.value();
  Map<String, String> _selection = const {};
  Map<String, String> _picked = const {};
  final _delayTimes = <String, String>{};
  String? _mode;
  int _watchers = 0;
  Timer? _poll;
  Timer? _soon;
  Future<void>? _reading;
  var _readAgain = false;

  /// Set by the backend that runs sing-box; with none, what needs it fails as
  /// unsupported.
  SingBoxEngineHost? host;

  /// libbox's CommandClient on Android; with none, Tailscale is unsupported.
  SingBoxTailnetHost? tailnet;

  /// An Android run's proxy port without the VPN, null while the VPN runs.
  int? Function()? serviceProxyPort;
  List<MeshStatus> _tailnets = const [];
  int _seq = 0;
  int? _mixedPort;
  bool _localTun = false;
  bool _allowLan = false;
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

  /// What the last patch asks a desktop build to add to the profile.
  SingBoxLocalInbounds get localInbounds => (
    tun: _localTun,
    mixedPort: _mixedPort ?? defaultMixedPort,
    allowLan: _allowLan,
  );

  void attach(SingBoxConfig config) {
    _running?.clash.close();
    final running = _running = _Running(
      config,
      _clashApiFactory(config.clashApiController, config.clashApiSecret),
    );
    _trafficBase = (up: 0, down: 0);
    _picked = const {};
    _delayTimes.clear();
    _moveEpoch();
    _settled = _settle(running);
    _engine.add(_status);
    _changed();
  }

  void detach() {
    _running?.clash.close();
    _running = null;
    _tailnets = const [];
    _moveEpoch();
    _engine.add(_status);
    _changed();
  }

  Future<void> dispose() async {
    detach();
    _poll?.cancel();
    _soon?.cancel();
    await _engine.close();
    await _listings.close();
    await _delays.close();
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
  Future<void> debugCrash() async => throw _unsupported('crash for debugging');

  @override
  Future<EngineStatus> engineStatus() async => _status;

  @override
  Stream<EngineStatus> watchEngineStatus() async* {
    yield _status;
    yield* _engine.stream;
  }

  @override
  Future<MeshStatus> tailnetStatus(String endpoint) async {
    _tailnetHost('report Tailscale status');
    return _tailnets.where((s) => s.endpoint == endpoint).firstOrNull ??
        (throw _notRunning);
  }

  @override
  Stream<List<MeshStatus>> watchTailnets() {
    final host = tailnet;
    if (host == null) {
      return Stream.error(_unsupported('report Tailscale status'));
    }
    return host.watch().map((statuses) => _tailnets = statuses);
  }

  @override
  Future<void> setExitNode(String endpoint, String peer) async =>
      _tailnetHost('set a Tailscale exit node').setExitNode(endpoint, peer);

  @override
  Future<void> logoutTailnet(String endpoint) async =>
      _tailnetHost('log out of Tailscale').logout(endpoint);

  @override
  Future<MeshPingResult> pingPeer(
    String endpoint,
    String addr, {
    required Duration timeout,
  }) async => _tailnetHost('ping over Tailscale').ping(endpoint, addr, timeout);

  SingBoxTailnetHost _tailnetHost(String what) =>
      tailnet ?? (throw _unsupported(what));

  /// sing-box runs through the Android bridge or the desktop runner.
  @override
  Future<void> startEngine() async {
    await _host('start').startEngine();
  }

  @override
  Future<void> stopEngine() async {
    await _host('stop').stopEngine();
  }

  SingBoxEngineHost _host(String what) =>
      host ?? (throw _unsupported('$what over the Clash API'));

  @override
  Future<List<WarningInfo>> applyConfig({
    String? profilePath,
    JsonMap? overlay,
    Map<String, String> selection = const {},
    required CoreOptionsArg options,
    JsonMap? host,
    int? generation,
  }) async {
    final apply = _host('apply a profile');
    _selection = Map.of(selection);
    await apply.applyProfile(profilePath);
    _moveRoute();
    await _settled;
    return const [];
  }

  /// Only the mode changes live, and only to a `clash_mode` the config's
  /// rules match; the rest takes a new config and a reload.
  @override
  Future<int> patchConfig(ConfigPatch patch, {int? generation}) async {
    final local = localInbounds;
    _mixedPort = patch.mixedPort ?? _mixedPort;
    _localTun = patch.tun?.enable ?? _localTun;
    _allowLan = patch.allowLan ?? _allowLan;
    final mode = patch.mode;
    if (mode != null && _running != null) await _settled;
    final asked = mode != null && _mode != null && mode != _mode;
    final previous = _mode;
    _mode = mode ?? _mode;
    if (localInbounds != local) await host?.reinject();
    final running = _running;
    if (mode == null || running == null || running.config.clashModes.isEmpty) {
      return _seq;
    }
    final target = clashModeOf(mode, running.config.clashModes);
    if (target == null) {
      if (!asked) return _seq;
      _mode = previous;
      throw CoreMethodException(
        code: 'invalid_params',
        message: 'no clash_mode $mode in the sing-box config',
        details: {'clashMode': mode},
      );
    }
    final current = (await running.clash.configs())['mode'] as String? ?? '';
    if (current == target) return _seq;
    await running.clash.setMode(target);
    _moveRoute();
    return ++_seq;
  }

  /// An unnamed mode reads as rule; asking for it again is not an error.
  @override
  Future<GeneralStateDto> general() async {
    final running = _running ?? (throw _notRunning);
    await _settled;
    final mixedPort = running.mixedPort ?? _mixedPort;
    if (mixedPort == null) {
      throw const CoreMethodException(
        code: 'conflict',
        message: 'the sing-box config has no mixed inbound',
      );
    }
    final configs = await running.clash.configs();
    final proxies = await running.clash.proxies();
    final mode = (configs['mode'] as String? ?? '').toLowerCase();
    final general = Mode.values.asNameMap().containsKey(mode)
        ? mode
        : Mode.rule.name;
    _mode = general;
    return GeneralStateDto(
      seq: _seq,
      general: GeneralSettings(
        mode: general,
        logLevel: logLevelNameOf(configs['log-level'] as String? ?? ''),
        mixedPort: mixedPort,
      ),
      selections: selectionsOf(proxies),
    );
  }

  @override
  Future<List<IssueInfo>> validateConfig(String profilePath) async =>
      _host('validate a profile').validateProfile(profilePath);

  /// sing-box keeps nothing per profile beyond its cache file.
  @override
  Future<void> clearEffect(int profileId) async {}

  /// The whole listing on listening, then each change; empty while stopped.
  @override
  Stream<ProxyUpdate> watchProxies() {
    late final StreamController<ProxyUpdate> controller;
    StreamSubscription<ProxyGroupsDto>? listings;
    String? last;
    controller = StreamController<ProxyUpdate>(
      onListen: () {
        listings = _listings.stream.listen((groups) {
          final key = _listingKey(groups);
          if (key == last) return;
          last = key;
          controller.add(_ProxiesListing(groups));
        }, onError: controller.addError);
        _watch();
        unawaited(_refresh());
      },
      onCancel: () async {
        _unwatch();
        await listings?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Future<SelectResult> selectProxy(String group, String proxy) async {
    final running = _running ?? (throw _notRunning);
    await _settled;
    await running.clash.select(group, proxy);
    _selection = {..._selection, group: proxy};
    final changed = _picked[group] != proxy;
    _picked = {..._picked, group: proxy};
    _changed();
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
      return DelayResult(name: proxy, url: url ?? target, value: delay);
    } on CoreMethodException catch (error) {
      if (error.code == 'timeout') {
        return DelayResult(name: proxy, url: url ?? target, value: -1);
      }
      if (error.code == 'unavailable') {
        return DelayResult(name: proxy, url: url ?? target, value: -2);
      }
      rethrow;
    } finally {
      _changedSoon();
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
      _changedSoon();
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
    void emit() {
      if (!controller.isClosed) controller.add(_stamp);
    }

    controller = StreamController<RouteStampDto>(
      onListen: () {
        moves = _routeMoved.stream.listen((_) => emit());
        _watch();
        emit();
        unawaited(_refresh());
      },
      onCancel: () async {
        _unwatch();
        await moves?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  /// Delays are only those urltest groups measure on their own.
  @override
  Stream<List<CoreEventDto>> watchEvents({
    bool delays = false,
    bool state = false,
  }) => delays ? _delays.stream : _silent();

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
        error: probeErrorUnsupported,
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
    final route =
        _probeRoute(proxy) ??
        (throw _unsupported('check services through one node'));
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
      proxyPort: direct
          ? null
          : running.mixedPort ?? _serviceMixedPort(running),
      stamp: _stamp,
      chainsOf: direct
          ? null
          : (host) => connectionChainsTo(running.clash.connections, host),
    );
  }
}

/// A stream for what sing-box never reports: it stays open and quiet.
Stream<T> _silent<T>() => Stream<T>.multi((_) {});

/// The one sing-box Clash API client the app reaches sing-box through.
final singBoxCoreApi = SingBoxCoreApi();
