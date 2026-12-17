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

void main() {
  late FakeClashServer server;
  late SingBoxCoreApi api;
  late String selected;
  late String mode;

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
      'hk': {'type': 'Shadowsocks'},
      'jp': {'type': 'VLESS'},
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
    expect(down.url, singBoxDefaultTestUrl);
    final timeouts = [for (final r in server.requests) r.query['timeout']];
    expect(timeouts, ['1', '$singBoxMaxDelayTimeout', '5000']);
  });

  test('a group delay test reads each member', () async {
    api.attach(config());
    server.json('GET', '/group/auto/delay', {'hk': 70, 'jp': 90});

    expect(await api.testGroupDelay('auto'), {'hk': 70, 'jp': 90});
    expect(server.sent('GET', '/group/auto/delay').single.query, {
      'timeout': '5000',
    });
  });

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

  test('memory leaves out the zero sing-box always sends first', () async {
    api.attach(config());
    server.socket('/memory', (socket, request) {
      for (final inuse in [0, 2048, 0]) {
        socket.add(jsonEncode({'inuse': inuse, 'oslimit': 0}));
      }
      socket.listen((_) {});
    });

    expect(await api.watchMemory().take(2).toList(), [2048, 0]);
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
    expect(api.readySession, isNull);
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
}
