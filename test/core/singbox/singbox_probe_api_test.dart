import 'dart:convert';
import 'dart:io';

import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/core/singbox/probe.dart';
import 'package:mew_box/core/singbox/singbox_core_api.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_clash_server.dart';

Matcher _failsWith(String code) =>
    throwsA(isA<CoreMethodException>().having((e) => e.code, 'code', code));

JsonMap _profile({bool mixed = true}) => {
  'inbounds': [
    if (mixed) {'type': 'mixed', 'tag': 'mixed-in', 'listen_port': 2080},
  ],
  'outbounds': [
    {
      'type': 'selector',
      'tag': 'Proxy',
      'outbounds': ['hk', 'jp'],
    },
    {'type': 'shadowsocks', 'tag': 'hk', 'server': 'hk.example.com'},
    {'type': 'vless', 'tag': 'jp', 'server': 'jp.example.com'},
  ],
};

void main() {
  late FakeClashServer server;
  late SingBoxCoreApi api;
  late String selected;
  final fetched = <({Uri url, int? port})>[];

  SingBoxConfig config({bool mixed = true}) => SingBoxConfig(
    json: jsonEncode(_profile(mixed: mixed)),
    clashApiController: server.controller,
    clashApiSecret: 'secret',
    clashModes: const ['Rule'],
  );

  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    fetched.clear();
    server = await FakeClashServer.start();
    selected = 'hk';
    api = SingBoxCoreApi(
      proxyPollInterval: const Duration(milliseconds: 20),
      fetch: (url, {proxyPort, required timeout, whileOpen}) async {
        fetched.add((url: url, port: proxyPort));
        if (whileOpen != null) await whileOpen();
        return const ProbeResponse(200, 'ip=1.2.3.4\nloc=HK\n', delay: 12);
      },
    );
    server.on(
      'GET',
      '/proxies',
      (_) => (
        status: 200,
        body: {
          'proxies': {
            'Proxy': {
              'type': 'Selector',
              'now': selected,
              'all': ['hk', 'jp'],
            },
            'hk': {'type': 'Shadowsocks'},
            'jp': {'type': 'VLESS'},
          },
        },
      ),
    );
    server.on('PUT', '/proxies/Proxy', (request) {
      selected = (request.body! as Map)['name'] as String;
      return (status: 204, body: null);
    });
    server.json('GET', '/connections', {
      'connections': [
        {
          'metadata': {'host': 'www.cloudflare.com'},
          'chains': [selected, 'Proxy'],
        },
      ],
    });
  });

  tearDown(() async {
    await api.dispose();
    await server.close();
  });

  test('while sing-box is stopped the routed lookup leaves straight out and '
      'a pinned node fails', () async {
    final routed = await api.outboundIp('', const [
      'https://www.cloudflare.com/cdn-cgi/trace',
    ], timeout: 1000);
    final direct = await api.checkServices('DIRECT', const [
      'cloudflare',
    ], timeout: 1000);

    expect(routed.error, isNull);
    expect(routed.chains, isEmpty);
    expect(routed.stamp.running, isFalse);
    expect(direct.single.status, 'available');
    expect([for (final f in fetched) f.port], [null, null]);
    expect(server.sent('GET', '/connections'), isEmpty);
    await expectLater(
      api.outboundIp('jp', const ['https://x.example'], timeout: 1000),
      _failsWith('core_unavailable'),
    );
  });

  test('the exit IP goes through the mixed inbound with its chain', () async {
    api.attach(config());
    final result = await api.outboundIp('', const [
      'https://www.cloudflare.com/cdn-cgi/trace',
    ], timeout: 3000);

    expect(result.error, isNull);
    expect(result.delay, 12);
    expect(result.chains, ['hk', 'Proxy']);
    expect(result.stamp.running, isTrue);
    expect(fetched.single.port, 2080);
  });

  test('DIRECT skips the proxy and a pinned node is unsupported', () async {
    api.attach(config());
    final direct = await api.outboundIp('DIRECT', const [
      'https://www.cloudflare.com/cdn-cgi/trace',
    ], timeout: 3000);
    expect(direct.error, isNull);
    expect(direct.chains, isEmpty);
    expect(fetched.single.port, isNull);

    final pinned = await api.outboundIp('jp', const [
      'https://www.cloudflare.com/cdn-cgi/trace',
    ], timeout: 3000);
    expect(pinned.error, 'unsupported');
    await expectLater(
      api.checkServices('jp', const ['google'], timeout: 3000),
      _failsWith('unsupported'),
    );
  });

  test('without a mixed inbound requests take the device route', () async {
    api.attach(config(mixed: false));
    final items = await api.checkServices('', const [
      'cloudflare',
    ], timeout: 3000);

    expect(items.single.status, 'available');
    expect(items.single.region, 'HK');
    expect(fetched.single.port, isNull);
  });

  test('without the VPN on Android, probes go through the proxy port the '
      'service added', () async {
    int? servicePort = 7891;
    api.serviceProxyPort = () => servicePort;
    api.attach(config(mixed: false));
    const urls = ['https://www.cloudflare.com/cdn-cgi/trace'];

    await api.outboundIp('', urls, timeout: 3000);
    await api.checkServices('', const ['cloudflare'], timeout: 3000);
    servicePort = 0;
    await api.outboundIp('', urls, timeout: 3000);
    servicePort = null;
    await api.outboundIp('', urls, timeout: 3000);

    expect([for (final f in fetched) f.port], [7891, 7891, 7890, null]);
  });

  test(
    'a profile\'s own proxy inbound wins over the service\'s port',
    () async {
      api.serviceProxyPort = () => 7891;
      api.attach(config());

      await api.outboundIp('', const [
        'https://www.cloudflare.com/cdn-cgi/trace',
      ], timeout: 3000);

      expect(fetched.single.port, 2080);
    },
  );

  test('the route moves on attach, a pick and a group moving', () async {
    final stamps = <RouteStampDto>[];
    final watching = api.watchRoute().listen(stamps.add);
    await pumpEventQueue();
    expect(stamps.single.running, isFalse);

    api.attach(config());
    await eventually(() => stamps.length >= 2);
    final attached = stamps.last;
    expect(attached.running, isTrue);
    expect(attached.epoch, greaterThan(stamps.first.epoch));

    await api.selectProxy('Proxy', 'jp');
    await eventually(() => stamps.last.version > attached.version);
    final picked = stamps.last.version;

    await Future<void>.delayed(const Duration(milliseconds: 60));
    selected = 'hk';
    await eventually(() => stamps.last.version > picked);

    api.detach();
    await eventually(() => !stamps.last.running);
    await watching.cancel();
  });
}
