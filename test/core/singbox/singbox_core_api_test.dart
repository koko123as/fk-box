import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/singbox/clash_mapping.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/core/singbox/singbox_core_api.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_clash_server.dart';

Matcher _failsWith(String code) =>
    throwsA(isA<CoreMethodException>().having((e) => e.code, 'code', code));

const _profile = {
  'inbounds': [
    {'type': 'mixed', 'tag': 'mixed-in', 'listen_port': 2080},
  ],
  'outbounds': [
    {
      'type': 'selector',
      'tag': 'Proxy',
      'outbounds': ['auto', 'hk', 'jp'],
    },
    {
      'type': 'urltest',
      'tag': 'auto',
      'outbounds': ['hk', 'jp'],
      'url': 'https://cp.cloudflare.com',
    },
    {'type': 'shadowsocks', 'tag': 'hk', 'server': 'hk.example.com'},
    {'type': 'vless', 'tag': 'jp', 'server': 'jp.example.com'},
    {'type': 'direct', 'tag': 'direct'},
  ],
};

const JsonMap _selector = {
  'type': 'selector',
  'outbounds': ['hk', 'jp'],
  'default': 'jp',
};

JsonMap _connection(String id, {int upload = 0}) => {
  'id': id,
  'metadata': {
    'network': 'udp',
    'type': 'mixed/mixed-in',
    'sourceIP': '127.0.0.1',
    'destinationIP': '',
    'sourcePort': '50000',
    'destinationPort': '53',
    'host': 'dns.google',
    'dnsMode': 'normal',
    'processPath': '',
  },
  'upload': upload,
  'download': 0,
  'start': '2026-12-17T01:00:00+08:00',
  'chains': ['direct'],
  'rule': 'final',
  'rulePayload': '',
};

/// One connection that opened after the meter did and has sent [up] bytes.
JsonMap _movingConnections(int up) => {
  'uploadTotal': up,
  'downloadTotal': 0,
  'connections': [
    {
      'id': 'a',
      'start': DateTime.now().add(const Duration(minutes: 1)).toIso8601String(),
      'upload': up,
      'download': 0,
      'chains': ['direct'],
      'metadata': {'host': 'www.example.com'},
    },
  ],
};

final class _Host implements SingBoxEngineHost {
  _Host(this.onApply);

  final void Function() onApply;
  var reinjected = 0;

  @override
  Future<void> startEngine() async {}

  @override
  Future<void> stopEngine() async {}

  @override
  Future<void> applyProfile(String? profilePath) async => onApply();

  @override
  Future<List<IssueInfo>> validateProfile(String profilePath) async => const [];

  @override
  Future<void> reinject() async => reinjected++;
}

void main() {
  late FakeClashServer server;
  late SingBoxCoreApi api;
  late String selected;
  late String mode;
  late Map<String, List<JsonMap>> history;

  SingBoxConfig config({List<String> modes = const ['Direct', 'Rule']}) {
    return SingBoxConfig(
      json: jsonEncode(_profile),
      clashApiController: server.controller,
      clashApiSecret: 'secret',
      clashModes: modes,
    );
  }

  JsonMap proxies() => {
    'proxies': {
      'GLOBAL': {
        'type': 'Fallback',
        'now': 'Proxy',
        'all': ['Proxy', 'auto', 'hk', 'jp'],
      },
      'direct': {'type': 'Direct'},
      'hk': {'type': 'Shadowsocks', 'history': ?history['hk']},
      'jp': {'type': 'VLESS', 'history': ?history['jp']},
      'auto': {
        'type': 'URLTest',
        'now': 'hk',
        'all': ['hk', 'jp'],
      },
      'Proxy': {
        'type': 'Selector',
        'now': selected,
        'all': ['auto', 'hk', 'jp'],
      },
    },
  };

  JsonMap configs() => {
    'mode': mode,
    'mode-list': ['Direct', 'Rule'],
    'log-level': 'warn',
  };

  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    server = await FakeClashServer.start();
    api = SingBoxCoreApi(proxyPollInterval: const Duration(hours: 1));
    selected = 'auto';
    mode = 'Rule';
    history = {};
    server.on('GET', '/proxies', (_) => (status: 200, body: proxies()));
    server.on('PUT', '/proxies/Proxy', (request) {
      selected = (request.body! as Map)['name'] as String;
      return (status: 204, body: null);
    });
    server.on('GET', '/configs', (_) => (status: 200, body: configs()));
    server.on('PATCH', '/configs', (request) {
      mode = (request.body! as Map)['mode'] as String;
      return (status: 204, body: null);
    });
    server.json('GET', '/connections', {
      'uploadTotal': 100,
      'downloadTotal': 200,
      'connections': [_connection('a')],
      'memory': 4096,
    });
  });

  tearDown(() async {
    await api.dispose();
    await server.close();
  });

  test('before attach the Core is out of reach and feeds stay idle', () async {
    expect((await api.engineStatus()).state, EngineState.created);
    await expectLater(api.general(), _failsWith('core_unavailable'));
    await expectLater(
      api.selectProxy('Proxy', 'hk'),
      _failsWith('core_unavailable'),
    );
    final logs = <List<LogEntry>>[];
    final errors = <Object>[];
    final watching = api.watchLogs().listen(logs.add, onError: errors.add);
    final listings = <ProxyGroupsDto>[];
    final proxies = api.watchProxies().listen(
      (update) => listings.add((update as ProxiesReset).groups),
      onError: errors.add,
    );
    await pumpEventQueue();
    await watching.cancel();
    await proxies.cancel();

    expect(logs, isEmpty);
    expect(errors, isEmpty);
    expect(listings.single.groups, isEmpty);
  });

  test('a feed opened while stopped follows the next run', () async {
    server.socket('/logs', (socket, request) {
      socket.add(jsonEncode({'type': 'info', 'payload': 'started'}));
      socket.listen((_) {});
    });
    final logs = <String>[];
    final watching = api.watchLogs().listen(
      (batch) => logs.add(batch.single.text),
    );
    await pumpEventQueue();
    expect(logs, isEmpty);

    api.attach(config());
    await eventually(() => logs.isNotEmpty);
    await watching.cancel();

    expect(logs, ['started']);
  });

  test('a stop empties the connections and the listing', () async {
    api.attach(config());
    final open = {
      'connections': [_connection('a')],
    };
    server.socket('/connections', (socket, request) {
      socket.add(jsonEncode(open));
      socket.listen((_) {});
    });
    final updates = <ConnectionUpdate>[];
    final connections = api.watchConnections().listen(updates.add);
    final listings = <ProxyGroupsDto>[];
    final proxies = api.watchProxies().listen(
      (update) => listings.add((update as ProxiesReset).groups),
    );
    await eventually(() => updates.isNotEmpty && listings.isNotEmpty);

    api.detach();
    await eventually(() => updates.length == 2 && listings.length == 2);
    await connections.cancel();
    await proxies.cancel();

    final reset = updates.last as ConnectionsReset;
    expect(reset.snapshot.connections, isEmpty);
    expect(listings.first.groups, isNotEmpty);
    expect(listings.last.groups, isEmpty);
  });

  group('while sing-box is stopped', () {
    test('the listing is the staged config\'s, and a pick shows at once and '
        'is made on the next run', () async {
      api.stage(config());
      final listings = <ProxyGroupsDto>[];
      final proxies = api.watchProxies().listen(
        (update) => listings.add((update as ProxiesReset).groups),
      );
      await eventually(() => listings.isNotEmpty);
      final stopped = listings.last;
      expect(stopped.order, ['Proxy', 'auto']);
      expect(stopped.groups.first.type, 'select');
      expect(stopped.groups.first.now, 'auto');
      expect(stopped.groups.first.all, ['auto', 'hk', 'jp']);
      expect(stopped.groups.last.type, 'url-test');
      expect(stopped.groups.last.now, isNull);
      expect(stopped.groups.last.testUrl, 'https://cp.cloudflare.com');
      expect(
        {for (final node in stopped.nodes) node.name: node.type},
        {'hk': 'ss', 'jp': 'vless', 'direct': 'direct'},
      );

      final picked = await api.selectProxy('Proxy', 'jp');
      expect(picked.changed, isFalse);
      await eventually(() => listings.last.groups.first.now == 'jp');
      await expectLater(
        api.selectProxy('Proxy', 'nowhere'),
        _failsWith('core_unavailable'),
      );
      await expectLater(
        api.selectProxy('auto', 'hk'),
        _failsWith('core_unavailable'),
      );
      expect(
        await api.proxyDefinition('hk'),
        containsPair('server', 'hk.example.com'),
      );
      expect(server.sent('PUT', '/proxies/Proxy'), isEmpty);

      api.attach(config());
      await eventually(() => listings.last.order.first == 'auto');
      await proxies.cancel();
      expect(selected, 'jp');
      expect(listings.last.groups.last.now, 'jp');
    });

    test('a selector starts on its default, and nothing staged lists '
        'nothing', () async {
      String? nowOf(Map<String, String> selection) => configProxyGroupsOf({
        'Proxy': _selector,
      }, selection: selection).groups.single.now;
      expect(nowOf(const {}), 'jp');
      expect(nowOf(const {'Proxy': 'hk'}), 'hk');
      expect(nowOf(const {'Proxy': 'gone'}), 'jp');

      api
        ..stage(config())
        ..stage(null);
      final listings = <ProxyGroupsDto>[];
      final proxies = api.watchProxies().listen(
        (update) => listings.add((update as ProxiesReset).groups),
      );
      await eventually(() => listings.isNotEmpty);
      await proxies.cancel();
      expect(listings.single.groups, isEmpty);
    });

    test('usage takes nothing and asks sing-box nothing', () async {
      expect((await api.takeUsage()).id, 0);
      expect(server.sent('GET', '/connections'), isEmpty);
    });
  });

  test('attach and detach drive the engine status', () async {
    final states = <EngineState>[];
    final stream = api.watchEngineStatus().map((status) => status.state);
    final watching = stream.listen(states.add);
    await eventually(() => states.isNotEmpty);

    api.attach(config());
    expect(api.isAttached, isTrue);
    expect(api.modes, ['Direct', 'Rule']);
    api.detach();
    await eventually(() => states.length == 3);
    await watching.cancel();

    expect(states, [
      EngineState.created,
      EngineState.running,
      EngineState.created,
    ]);
  });

  test('the listing maps groups and follows a pick', () async {
    api.attach(config());
    final listings = <ProxyGroupsDto>[];
    final stream = api.watchProxies().map((u) => (u as ProxiesReset).groups);
    final watching = stream.listen(listings.add);
    await eventually(() => listings.isNotEmpty);

    final first = listings.single;
    expect(first.order, ['auto', 'Proxy']);
    expect(first.groups.first.type, 'url-test');
    expect(first.groups.first.testUrl, 'https://cp.cloudflare.com');
    expect(first.groups.last.type, 'select');
    expect(first.groups.last.now, 'auto');
    final types = {for (final node in first.nodes) node.name: node.type};
    expect(types, {'direct': 'direct', 'hk': 'ss', 'jp': 'vless'});

    final result = await api.selectProxy('Proxy', 'jp');
    await eventually(() => listings.length == 2);
    await watching.cancel();

    expect(result, (changed: true, seq: 1));
    expect(server.sent('PUT', '/proxies/Proxy').single.body, {'name': 'jp'});
    expect(listings.last.groups.last.now, 'jp');
  });

  test('picking what is already picked changes nothing', () async {
    api.attach(config());

    final result = await api.selectProxy('Proxy', 'auto');

    expect(result, (changed: false, seq: 0));
  });

  test('a delay test reads milliseconds, a timeout and a failure', () async {
    api.attach(config());
    server.json('GET', '/proxies/hk/delay', {'delay': 88});
    const timeout = {'message': 'Timeout'};
    server.json('GET', '/proxies/jp/delay', timeout, status: 504);
    const failure = {'message': 'An error occurred in the delay test'};
    server.json('GET', '/proxies/direct/delay', failure, status: 503);

    final ok = await api.testDelay('hk', url: 'https://a.example', timeout: 1);
    final slow = await api.testDelay('jp', timeout: 100000);
    final down = await api.testDelay('direct', url: 'http://plain.example');

    expect(ok.value, 88);
    expect(ok.url, 'https://a.example');
    expect(slow.value, -1);
    expect(down.value, -2);
    expect(down.url, 'http://plain.example');
    final tests = [
      for (final r in server.requests)
        if (r.path.endsWith('/delay')) r.query,
    ];
    expect(
      [for (final q in tests) q['timeout']],
      ['1', '$singBoxMaxDelayTimeout', '5000'],
    );
    expect(tests.last['url'], singBoxDefaultTestUrl);
  });

  test(
    'a plain http URL is tested over https and kept under its own key',
    () async {
      api.attach(config());
      server.json('GET', '/proxies/hk/delay', {'delay': 42});

      final result = await api.testDelay('hk', url: 'http://cp.example');

      expect(result.value, 42);
      expect(result.url, 'http://cp.example');
      expect(
        server.sent('GET', '/proxies/hk/delay').single.query['url'],
        singBoxDefaultTestUrl,
      );
    },
  );

  test('connections stream whole, then as changes, and close', () async {
    api.attach(config());
    final first = {
      'connections': [_connection('a'), _connection('b')],
    };
    final second = {
      'connections': [_connection('b', upload: 9), _connection('c')],
    };
    server.socket('/connections', (socket, request) {
      socket.add(jsonEncode(first));
      socket.add(jsonEncode(second));
      socket.listen((_) {});
    });
    server.command('DELETE', '/connections/b');
    server.command('DELETE', '/connections');

    final stream = api.watchConnections(maxBatchMs: 250);
    final updates = await stream.take(2).toList();

    final reset = (updates.first as ConnectionsReset).snapshot;
    expect(reset.connections.map((c) => c.host), ['dns.google', 'dns.google']);
    expect(reset.connections.first.inboundType, 'mixed');
    expect(reset.connections.first.destinationIp, isNull);
    final delta = (updates.last as ConnectionsChanged).delta;
    final ids = {for (final c in reset.connections) c.id};
    expect(delta.closed, [ids.first]);
    expect(delta.counters.single.id, ids.last);
    expect(ids, isNot(contains(delta.opened.single.id)));
    expect(server.sent('GET', '/connections').single.query, {
      'interval': '250',
    });

    await api.closeConnections(ids: [ids.last, 999]);
    await api.closeConnections();

    expect(server.sent('DELETE', '/connections/b'), hasLength(1));
    expect(server.sent('DELETE', '/connections'), hasLength(1));
  });

  test('traffic counts totals on from what sing-box moved', () async {
    api.attach(config());
    const moved = [
      {'up': 10, 'down': 20},
      {'up': 10, 'down': 20},
      {'up': 0, 'down': 5},
    ];
    server.socket('/traffic', (socket, request) {
      for (final sample in moved) {
        socket.add(jsonEncode(sample));
      }
      socket.listen((_) {});
    });

    final samples = await api.watchTraffic().take(3).toList();
    final changes = await api.watchTraffic(changesOnly: true).take(2).toList();

    final totals = [for (final s in samples) '${s.totalUp}/${s.totalDown}'];
    expect(totals, ['110/220', '120/240', '120/245']);
    expect([for (final s in changes) '${s.up}/${s.down}'], ['10/20', '0/5']);
  });

  test('a traffic reset counts from that moment', () async {
    api.attach(config());
    server.socket('/traffic', (socket, request) {
      socket.add(jsonEncode({'up': 1, 'down': 2}));
      socket.listen((_) {});
    });

    await api.resetTraffic();
    final sample = await api.watchTraffic().first;

    expect(sample.totalUp, 1);
    expect(sample.totalDown, 2);
  });

  test('a traffic reset with sing-box stopped is no failure', () async {
    await api.resetTraffic();

    expect(api.isAttached, isFalse);
  });

  test('logs stream at the level asked for', () async {
    api.attach(config());
    server.socket('/logs', (socket, request) {
      socket.add(jsonEncode({'type': 'warn', 'payload': 'dial timeout'}));
      socket.listen((_) {});
    });

    final batch = await api.watchLogs(level: LogLevel.warning).first;

    expect(batch.single.level, 'warning');
    expect(batch.single.text, 'dial timeout');
    expect(server.sent('GET', '/logs').single.query, {'level': 'warn'});
    expect(await api.watchLogs(level: LogLevel.silent).toList(), isEmpty);
  });

  test('with the CommandClient logging warnings and errors, the log watch '
      'leaves them out', () async {
    api
      ..commandClientLogs = true
      ..attach(config());
    server.socket('/logs', (socket, request) {
      for (final type in ['error', 'warn', 'info']) {
        socket.add(jsonEncode({'type': type, 'payload': '$type line'}));
      }
      socket.listen((_) {});
    });

    final batch = await api.watchLogs().first;

    expect(batch.single.text, 'info line');
  });

  test('stats read the memory and open connections', () async {
    api.attach(config());

    final stats = await api.stats();

    expect(stats.rss, 4096);
    expect(stats.connections, 1);
  });

  test('the mode switches to a clash_mode of the config', () async {
    api.attach(config());

    final seq = await api.patchConfig(const ConfigPatch(mode: 'direct'));
    final same = await api.patchConfig(const ConfigPatch(mode: 'direct'));

    expect(seq, 1);
    expect(same, 1);
    expect(server.sent('PATCH', '/configs').single.body, {'mode': 'Direct'});
    await expectLater(
      api.patchConfig(const ConfigPatch(mode: 'global')),
      _failsWith('invalid_params'),
    );
  });

  test('a config without clash_mode leaves the mode alone', () async {
    api.attach(config(modes: const []));

    expect(await api.patchConfig(const ConfigPatch(mode: 'global')), 0);
    expect(server.sent('PATCH', '/configs'), isEmpty);
  });

  test('general reads the mode, level, port and picks', () async {
    api.attach(config());
    mode = 'Direct';

    final state = await api.general();

    expect(state.general.mode, 'direct');
    expect(state.general.logLevel, 'warning');
    expect(state.general.mixedPort, 2080);
    expect(state.selections, {'Proxy': 'auto'});
  });

  test('general without a mixed inbound of the profile still reads the mode '
      'and picks', () async {
    api.attach(
      SingBoxConfig(
        json: jsonEncode({
          ..._profile,
          'inbounds': [
            {'type': 'tun', 'tag': 'tun-in'},
            {'type': 'mixed', 'tag': singBoxMixedTag, 'listen_port': 7890},
          ],
        }),
        clashApiController: server.controller,
        clashApiSecret: 'secret',
        clashModes: const ['Direct', 'Rule'],
      ),
    );
    mode = 'Direct';

    final state = await api.general();

    expect(state.general.mode, 'direct');
    expect(state.general.mixedPort, isNull);
    expect(state.selections, {'Proxy': 'auto'});
  });

  test('the DNS cache flushes through the Clash API', () async {
    api.attach(config());
    server.command('POST', '/cache/dns/flush');

    await api.clearDnsCache();

    expect(server.sent('POST', '/cache/dns/flush'), hasLength(1));
  });

  test('a definition is the outbound as the config writes it', () async {
    api.attach(config());

    expect(await api.proxyDefinition('hk'), {
      'type': 'shadowsocks',
      'tag': 'hk',
      'server': 'hk.example.com',
    });
    expect(await api.proxyDefinition('nope'), isNull);
  });

  test('what sing-box does not offer fails as unsupported', () async {
    api.attach(config());

    await expectLater(
      api.applyConfig(options: const CoreOptionsArg(testUrl: '')),
      _failsWith('unsupported'),
    );
  });

  test('usage is what connections moved since the last acked take', () async {
    api.attach(config());
    var up = 100;
    server.on(
      'GET',
      '/connections',
      (_) => (
        status: 200,
        body: {
          'uploadTotal': up,
          'downloadTotal': 0,
          'connections': [
            {
              'id': 'a',
              'start': DateTime.now()
                  .add(const Duration(minutes: 1))
                  .toIso8601String(),
              'upload': up,
              'download': 0,
              'chains': ['hk', 'Proxy'],
              'metadata': {
                'processPath': 'com.example.app (10086)',
                'host': 'www.example.com',
              },
            },
          ],
        },
      ),
    );

    final first = await api.takeUsage();
    expect(first.id, isNot(0));
    expect(first.entries.single.app, 'com.example.app');
    expect(first.entries.single.up, 100);

    final again = await api.takeUsage();
    expect(again.id, greaterThan(first.id));
    expect(again.entries.fold<int>(0, (sum, e) => sum + e.up), 100);

    await api.ackUsage(again.id);
    expect((await api.takeUsage()).id, 0);

    up = 150;
    final next = await api.takeUsage();
    expect(next.entries.single.up, 50);
    await api.ackUsage(next.id);

    await api.stopUsage();
    up = 170;
    expect((await api.takeUsage()).entries.single.up, 170);
  });

  test('usage kept before a detach leaves with the next take', () async {
    var up = 100;
    server.on(
      'GET',
      '/connections',
      (_) => (status: 200, body: _movingConnections(up)),
    );
    api.attach(config());

    await api.keepUsage();
    expect(server.sent('GET', '/connections'), isEmpty);

    await api.ackUsage((await api.takeUsage()).id);
    up = 160;
    await api.keepUsage();
    api.detach();

    final last = await api.takeUsage();
    expect(last.entries.single.up, 60);
    await api.ackUsage(last.id);
    expect((await api.takeUsage()).id, 0);
  });
  group('the mode', () {
    test('an app mode the config lacks is left alone until the user asks '
        'for it', () async {
      api.attach(config(modes: const ['Global', 'Direct']));

      expect(await api.patchConfig(const ConfigPatch(mode: 'rule')), 0);
      expect(
        await api.patchConfig(const ConfigPatch(mode: 'rule', mixedPort: 1)),
        0,
      );
      expect(server.sent('PATCH', '/configs'), isEmpty);

      expect(await api.patchConfig(const ConfigPatch(mode: 'global')), 1);
      expect(server.sent('PATCH', '/configs').single.body, {'mode': 'Global'});
    });

    test(
      'Rule, which sing-box adds as its default, is switched back to',
      () async {
        mode = 'Global';
        api.attach(config(modes: const ['Rule', 'Global', 'Direct']));
        await api.general();

        expect(await api.patchConfig(const ConfigPatch(mode: 'rule')), 1);
        expect(server.sent('PATCH', '/configs').single.body, {'mode': 'Rule'});
      },
    );

    test('a mode asked for while sing-box is stopped waits for the next '
        'run', () async {
      expect(await api.patchConfig(const ConfigPatch(mode: 'rule')), 0);
      expect(await api.patchConfig(const ConfigPatch(mode: 'global')), 0);
      expect(server.sent('PATCH', '/configs'), isEmpty);

      api.attach(config(modes: const ['Rule', 'Global', 'Direct']));
      await eventually(() => server.sent('PATCH', '/configs').isNotEmpty);

      expect(server.sent('PATCH', '/configs').single.body, {'mode': 'Global'});
    });
  });

  group('the picks', () {
    test('a run that starts from another pick takes the app\'s back', () async {
      api.attach(config());
      await api.selectProxy('Proxy', 'jp');
      api.detach();
      selected = 'hk';

      api.attach(config());
      await eventually(() => selected == 'jp');

      expect(server.sent('PUT', '/proxies/Proxy').last.body, {'name': 'jp'});
    });

    test('a profile applied with picks puts back each one its selectors '
        'still hold', () async {
      api.host = _Host(() => api.attach(config()));

      await api.applyConfig(
        selection: const {'Proxy': 'hk', 'auto': 'jp', 'Gone': 'hk'},
        options: const CoreOptionsArg(testUrl: ''),
      );

      expect(selected, 'hk');
      expect(server.sent('PUT', '/proxies/Proxy').single.body, {'name': 'hk'});
      expect(server.sent('PUT', '/proxies/auto'), isEmpty);
      expect(server.sent('PUT', '/proxies/Gone'), isEmpty);
    });

    test('a pick needs no listing read of its own', () async {
      api.attach(config());
      await api.general();
      final reads = server.sent('GET', '/proxies').length;

      final result = await api.selectProxy('Proxy', 'jp');

      expect(result, (changed: true, seq: 1));
      expect(server.sent('GET', '/proxies'), hasLength(reads));
    });
  });

  group('the listing', () {
    test('a change asked for while it is read reads it again', () async {
      api.attach(config());
      await api.general();
      final gate = Completer<void>();
      var gated = true;
      server.on('GET', '/proxies', (_) async {
        final body = proxies();
        if (gated) await gate.future;
        return (status: 200, body: body);
      });
      final listings = <String?>[];
      final watching = api
          .watchProxies()
          .map((u) => (u as ProxiesReset).groups.groups.last.now)
          .listen(listings.add);
      final before = server.sent('GET', '/proxies').length;
      await eventually(() => server.sent('GET', '/proxies').length > before);

      await api.selectProxy('Proxy', 'jp');
      gated = false;
      gate.complete();
      await eventually(() => listings.lastOrNull == 'jp');
      await watching.cancel();

      expect(listings, ['auto', 'jp']);
    });

    test('the listing and the route share one poll, which ends with the '
        'last watcher', () async {
      final polled = SingBoxCoreApi(
        proxyPollInterval: const Duration(milliseconds: 50),
      );
      addTearDown(polled.dispose);
      polled.attach(config());
      final proxies = polled.watchProxies().listen((_) {});
      final route = polled.watchRoute().listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final start = server.sent('GET', '/proxies').length;

      await Future<void>.delayed(const Duration(milliseconds: 500));
      final polls = server.sent('GET', '/proxies').length - start;
      await proxies.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final routeAlone = server.sent('GET', '/proxies').length;
      await route.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final stopped = server.sent('GET', '/proxies').length;
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(polls, inInclusiveRange(1, 13));
      expect(routeAlone, greaterThan(start + polls));
      expect(server.sent('GET', '/proxies'), hasLength(stopped));
    });

    test('a group of delay tests settles as one listing read', () async {
      api.attach(config());
      server.json('GET', '/proxies/hk/delay', {'delay': 50});
      final watching = api.watchProxies().listen((_) {});
      await api.general();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final before = server.sent('GET', '/proxies').length;

      await Future.wait([
        for (var i = 0; i < 20; i++) api.testDelay('hk', timeout: 1000),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await watching.cancel();

      expect(
        server.sent('GET', '/proxies').length - before,
        inInclusiveRange(1, 2),
      );
    });

    test('a urltest group\'s own checks report each member\'s delay under '
        'its URL, once', () async {
      history = {
        'hk': [
          {'time': '2026-12-17T10:00:00Z', 'delay': 70},
        ],
        'jp': [
          {'time': '2026-12-17T10:00:00Z', 'delay': 0},
        ],
      };
      api.attach(config());
      final events = <CoreEventDto>[];
      final delays = api.watchEvents(delays: true).listen(events.addAll);
      final watching = api.watchProxies().listen((_) {});
      await eventually(() => events.isNotEmpty);
      await api.selectProxy('Proxy', 'jp');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await watching.cancel();
      await delays.cancel();

      final result = (events.single as DelayEvent).result;
      expect(result.name, 'hk');
      expect(result.url, 'https://cp.cloudflare.com');
      expect(result.value, 70);
    });
  });

  test('LAN access rebuilds the added mixed inbound to take the LAN', () async {
    final host = _Host(() {});
    api.host = host;
    expect(api.localInbounds.allowLan, isFalse);

    await api.patchConfig(const ConfigPatch(allowLan: true));
    await api.patchConfig(const ConfigPatch(allowLan: true));

    expect(api.localInbounds.allowLan, isTrue);
    expect(host.reinjected, 1);
  });
}
