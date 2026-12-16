import 'dart:async';
import 'dart:math';

import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/enum/enum.dart';

import 'clash_api.dart';
import 'clash_mapping.dart';
import 'config.dart';
import 'run_feed.dart';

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
}

final class _ProxiesListing extends ProxiesReset {
  @override
  final ProxyGroupsDto groups;

  const _ProxiesListing(this.groups);
}

/// [CoreApi] over sing-box's Clash API. It reaches sing-box once [attach]
/// hands it the controller and secret the config pipeline injected; until
/// then, and after [detach], a call fails as a Core out of reach and a feed
/// stays idle. What only a running Concord offers fails with `unsupported`.
final class SingBoxCoreApi implements CoreApi {
  final SingBoxClashApiFactory _clashApiFactory;

  /// How often the proxy listing is read again: sing-box pushes no change,
  /// and a urltest group moves on its own.
  final Duration proxyPollInterval;

  final _engine = StreamController<EngineStatus>.broadcast();
  final _proxiesChanged = StreamController<void>.broadcast();
  final _ids = ConnectionIds();
  _Running? _running;

  /// Set by the backend that runs sing-box; with none, what needs it fails as
  /// unsupported.
  SingBoxEngineHost? host;
  int _seq = 0;
  int? _mixedPort;
  ({int up, int down}) _trafficBase = (up: 0, down: 0);

  SingBoxCoreApi({
    SingBoxClashApiFactory? clashApi,
    this.proxyPollInterval = const Duration(seconds: 5),
  }) : _clashApiFactory = clashApi ?? _clashApiOf;

  /// The `clash_mode` values the running config's rules match, which are the
  /// modes [patchConfig] can switch between.
  List<String> get modes => _running?.config.clashModes ?? const [];

  bool get isAttached => _running != null;

  void attach(SingBoxConfig config) {
    _running?.clash.close();
    _running = _Running(
      config,
      _clashApiFactory(config.clashApiController, config.clashApiSecret),
    );
    _trafficBase = (up: 0, down: 0);
    _engine.add(_status);
    _proxiesChanged.add(null);
  }

  void detach() {
    _running?.clash.close();
    _running = null;
    _engine.add(_status);
    _proxiesChanged.add(null);
  }

  Future<void> dispose() async {
    detach();
    await _engine.close();
    await _proxiesChanged.close();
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
      connections: (open: open.length, udpFlows: null, natSlots: null),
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
  Future<MeshStatus> tailnetStatus() async =>
      throw _unsupported('Tailscale 状态');

  @override
  Stream<MeshStatus> watchTailnet() =>
      Stream.error(_unsupported('Tailscale 状态'));

  @override
  Future<void> setExitNode(String exitNode) async =>
      throw _unsupported('Tailscale 出口节点');

  @override
  Future<void> logoutTailnet() async => throw _unsupported('Tailscale 登出');

  @override
  Future<void> loginTailnet() async => throw _unsupported('Tailscale 登录');

  @override
  Future<MeshPingResult> pingPeer(
    String addr, {
    required Duration timeout,
  }) async => throw _unsupported('Tailscale ping');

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
    return const [];
  }

  /// Only the mode changes live, and only to a `clash_mode` the config's
  /// rules match; the rest takes a new config and a reload.
  @override
  Future<int> patchConfig(ConfigPatch patch, {int? generation}) async {
    final clash = _clash;
    _mixedPort = patch.mixedPort ?? _mixedPort;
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
        allowLan: false,
        ipv6: false,
        mixedPort: mixedPort,
        tcpConcurrent: false,
        findProcessMode: 'off',
      ),
      selections: selectionsOf(proxies),
    );
  }

  @override
  Future<List<IssueInfo>> validateConfig(String profilePath) async =>
      _host('校验配置').validateProfile(profilePath);

  @override
  Future<TextOutput> decryptConfig(
    String profilePath,
    String key, {
    String? outputFile,
  }) async => throw _unsupported('加密配置');

  @override
  Future<ConfigReadOutput> readConfig(
    String profilePath, {
    String? outputFile,
  }) async => throw _unsupported('读取 Clash 配置');

  @override
  Future<ProfileInspect> inspectProfile(String profilePath) async =>
      throw _unsupported('检查 Clash 配置');

  @override
  Future<ProfileOutbounds> profileOutbounds(String profilePath) async =>
      throw _unsupported('读取 Clash 配置的节点');

  @override
  Future<TextOutput> buildProfile(
    String profilePath,
    JsonMap overlay, {
    String? outputFile,
  }) async => throw _unsupported('生成 Clash 配置');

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

  @override
  Future<Map<int, String>> validateProxies(List<JsonMap> proxies) async =>
      throw _unsupported('校验 Clash 节点');

  @override
  Future<Map<int, String>> validateFilters(List<String> filters) async =>
      throw _unsupported('校验节点过滤器');

  @override
  Future<List<JsonMap>> convertSubscription(String profilePath) async =>
      throw _unsupported('转换订阅');

  @override
  Future<List<String>> encodeLinks(List<JsonMap> proxies) async =>
      throw _unsupported('生成分享链接');

  @override
  Future<List<List<JsonMap>>> decodeLinks(List<String> lines) async =>
      throw _unsupported('解析分享链接');

  /// sing-box's Clash API lists no providers.
  @override
  Future<List<ProviderInfo>> providers() async => const [];

  @override
  Future<ProviderInfo?> provider(String name) async => null;

  @override
  Future<void> updateProvider(String name) async => throw _unsupported('更新订阅源');

  @override
  Future<void> sideLoadProvider(String name, String data) async =>
      throw _unsupported('导入订阅源');

  @override
  Future<TextOutput> dumpRuleSet(
    String profilePath, {
    String? outputFile,
  }) async => throw _unsupported('导出规则集');

  @override
  Future<Object?> ruleList() async => throw _unsupported('Clash 规则列表');

  @override
  Future<RuleSetInfoDto> inspectRuleSet(String name, {String? url}) async =>
      throw _unsupported('检查规则集');

  @override
  Future<void> updateGeo(String kind) async =>
      throw _unsupported('更新 GeoIP 数据');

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
  Future<UsageBatch> takeUsage() async => throw _unsupported('分应用用量');

  @override
  int? get readySession => null;

  @override
  Future<void> ackUsage(int id) async => throw _unsupported('分应用用量');

  @override
  Future<void> stopUsage() async {}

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

  @override
  Stream<({List<DnsEntry> entries, int dropped})> watchDns() => _silent();

  @override
  Stream<RouteStampDto> watchRoute() => _silent();

  @override
  Stream<List<CoreEventDto>> watchEvents({
    bool delays = false,
    bool state = false,
  }) => _silent();

  @override
  Future<OutboundIp> outboundIp(
    String proxy,
    List<String> urls, {
    required int timeout,
    Duration? guard,
  }) async => throw _unsupported('出口 IP 检测');

  @override
  Future<List<ServiceItem>> checkServices(
    String proxy,
    List<String> names, {
    required int timeout,
    Duration? guard,
  }) async => throw _unsupported('服务检测');

  @override
  Future<JsonMap?> mitmCertificate() async => throw _unsupported('MITM');

  @override
  Future<JsonMap> generateMitmCertificate() async => throw _unsupported('MITM');

  @override
  Future<JsonMap> validateMitm(JsonMap config) async =>
      throw _unsupported('MITM');

  @override
  Future<String> issueMitmCertificate(String host) async =>
      throw _unsupported('MITM');

  @override
  Future<Object?> runMitmScript(String name, {Duration? guard}) async =>
      throw _unsupported('MITM');

  @override
  Future<Object?> mitmExchanges(int connectionId) async =>
      throw _unsupported('MITM');

  @override
  Future<MitmQueryAnswer> mitmQuery({
    MitmFilter filter = const MitmFilter(),
    int? before,
    int? limit,
    int? since,
    bool facets = false,
    int? rateFrom,
  }) async => throw _unsupported('MITM');

  @override
  Future<Object?> mitmExchange(int id) async => throw _unsupported('MITM');

  @override
  Future<Object?> mitmBody(int id, {required bool response}) async =>
      throw _unsupported('MITM');

  @override
  Future<T> readMitmModule<T>(
    String text, {
    Map<String, String> arguments = const {},
    Map<String, String> attachments = const {},
    String language = '',
    required T Function(JsonMap answer) read,
  }) async => throw _unsupported('MITM 模块');

  @override
  Future<JsonMap> mitmModuleStatus() async => throw _unsupported('MITM 模块');

  @override
  Future<void> fetchMitmModule({String? name}) async =>
      throw _unsupported('MITM 模块');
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
