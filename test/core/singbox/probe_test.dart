import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/service_probe.dart';
import 'package:mew_box/core/singbox/probe.dart';
import 'package:flutter_test/flutter_test.dart';

const _stamp = RouteStampDto(epoch: 2, version: 5, running: true);

typedef _Answer = FutureOr<ProbeResponse> Function(Uri url);

ProbeRoute _route(_Answer answer, {ProbeChains? chainsOf, int? port}) {
  return ProbeRoute(
    fetch: (url, {proxyPort, required timeout, whileOpen}) async {
      final response = await answer(url);
      if (whileOpen != null) await whileOpen();
      return response;
    },
    proxyPort: port,
    stamp: _stamp,
    chainsOf: chainsOf,
  );
}

void main() {
  setUpAll(() => HttpOverrides.global = null);

  group('serviceVerdictOf', () {
    test('any answer but a refusal or a server error is reachable', () {
      expect(
        serviceVerdictOf('google', const ProbeResponse(204, '')).status,
        'available',
      );
      expect(
        serviceVerdictOf('github', const ProbeResponse(404, '')).status,
        'available',
      );
      expect(
        serviceVerdictOf('netflix', const ProbeResponse(403, '')).status,
        'blocked',
      );
      expect(
        serviceVerdictOf('tiktok', const ProbeResponse(451, '')).status,
        'blocked',
      );
      expect(
        serviceVerdictOf('discord', const ProbeResponse(503, '')).status,
        'unavailable',
      );
    });

    test('a trace page gives the region and the address', () {
      const trace = 'fl=1\nip=203.0.113.9\nloc=jp\nwarp=off\n';
      final verdict = serviceVerdictOf(
        'claude',
        const ProbeResponse(200, trace),
      );
      expect(verdict, (status: 'available', region: 'JP', ip: '203.0.113.9'));
    });

    test('ChatGPT seen from a region OpenAI does not serve', () {
      const trace = 'ip=198.51.100.1\nloc=HK\n';
      expect(
        serviceVerdictOf('chatgpt', const ProbeResponse(200, trace)).status,
        'unsupported-region',
      );
      expect(
        serviceVerdictOf(
          'chatgpt',
          const ProbeResponse(200, 'loc=US\n'),
        ).status,
        'available',
      );
    });

    test('traceFieldsOf skips lines without a key', () {
      expect(traceFieldsOf('=x\nip=1.1.1.1\nnoise'), {'ip': '1.1.1.1'});
    });
  });

  test('serviceFailureOf tells a timeout from any other failure', () {
    expect(serviceFailureOf(TimeoutException('late')), 'timeout');
    expect(
      serviceFailureOf(const SocketException('Connection timed out')),
      'timeout',
    );
    expect(
      serviceFailureOf(const SocketException('Connection refused')),
      'failed',
    );
    expect(serviceFailureOf(const HttpException('reset')), 'failed');
  });

  test('each IP source body reads as an address', () {
    final bodies = {
      'https://www.cloudflare.com/cdn-cgi/trace': 'ip=1.0.0.1\nloc=US\n',
      'https://api.ip.sb/geoip': '{"ip":"1.0.0.2","country_code":"JP","asn":1}',
      'https://ipinfo.io/json': '{"ip":"1.0.0.3","country":"SG","org":"AS1"}',
      'https://ipwho.is': '{"ip":"1.0.0.4","country_code":"DE"}',
      'https://get.geojs.io/v1/ip/geo.json':
          '{"ip":"1.0.0.5","country_code":"FR"}',
      'https://api.country.is': '{"ip":"1.0.0.6","country":"GB"}',
      'https://api.ipquery.io/?format=json':
          '{"ip":"1.0.0.7","location":{"country_code":"NL"}}',
      'https://ident.me/json': '{"ip":"1.0.0.8","cc":"KR"}',
    };
    expect(bodies.keys.toSet(), ipInfoSources.keys.toSet());
    for (final MapEntry(key: url, value: body) in bodies.entries) {
      expect(parseIpInfoBody(url, body)?.ip, isNotEmpty, reason: url);
      expect(acceptIpInfoBody(url, body), isTrue, reason: url);
    }
    expect(acceptIpInfoBody('https://ipinfo.io/json', '[]'), isFalse);
    expect(acceptIpInfoBody('https://ipinfo.io/json', '{"ip":1}'), isFalse);
    expect(acceptIpInfoBody('https://unknown.example', 'ip=1'), isFalse);
  });

  group('probeOutboundIp', () {
    final urls = ipInfoSources.keys.take(3).toList();

    test(
      'falls back past a timeout and a body that is not an address',
      () async {
        final asked = <String>[];
        final result = await probeOutboundIp(
          _route((url) {
            asked.add('$url');
            if ('$url' == urls[0]) throw TimeoutException('late');
            if ('$url' == urls[1]) return const ProbeResponse(200, '<html>');
            return ProbeResponse(
              200,
              jsonEncode({'ip': '1.2.3.4', 'country': 'SG'}),
              delay: 42,
            );
          }, chainsOf: (host) async => ['sg-01', 'Proxy']),
          urls,
          timeout: const Duration(seconds: 6),
          accept: acceptIpInfoBody,
        );

        expect(asked, urls);
        expect(result.error, isNull);
        expect(result.url, urls[2]);
        expect(result.delay, 42);
        expect(result.chains, ['sg-01', 'Proxy']);
        expect(result.stamp.version, 5);
      },
    );

    test('a non-200 answer moves on as well', () async {
      final result = await probeOutboundIp(
        _route(
          (url) => '$url' == urls[0]
              ? const ProbeResponse(429, 'slow down')
              : const ProbeResponse(200, 'ip=9.9.9.9\nloc=DE\n'),
        ),
        urls,
        timeout: const Duration(seconds: 6),
      );
      expect(result.url, urls[1]);
    });

    test('says timeout only when every source timed out', () async {
      final late = await probeOutboundIp(
        _route((_) => throw TimeoutException('late')),
        urls,
        timeout: const Duration(seconds: 6),
      );
      expect(late.error, 'timeout');
      expect(late.body, isEmpty);

      final refused = await probeOutboundIp(
        _route((url) {
          if ('$url' == urls[0]) throw const SocketException('refused');
          throw TimeoutException('late');
        }),
        urls,
        timeout: const Duration(seconds: 6),
      );
      expect(refused.error, 'failed');
    });

    test('stops once the time is spent', () async {
      final result = await probeOutboundIp(
        _route((_) => const ProbeResponse(200, '')),
        urls,
        timeout: Duration.zero,
      );
      expect(result.error, 'timeout');
    });
  });

  group('probeServices', () {
    test('maps answers, timeouts and errors per service', () async {
      final items = await probeServices(
        _route((url) {
          switch (url.host) {
            case 'www.google.com':
              return const ProbeResponse(204, '', delay: 80);
            case 'www.netflix.com':
              throw TimeoutException('late');
            default:
              throw const SocketException('reset');
          }
        }, chainsOf: (host) async => ['hk']),
        ['google', 'netflix', 'github', 'nope'],
        timeout: const Duration(seconds: 3),
      );
      final byName = {for (final item in items) item.name: item};

      expect(byName['google']!.status, 'available');
      expect(byName['google']!.delay, 80);
      expect(byName['google']!.chains, ['hk']);
      expect(byName['netflix']!.status, 'timeout');
      expect(byName['github']!.status, 'failed');
      expect(byName['nope']!.status, 'failed');
      expect(items.every((item) => item.stamp.epoch == 2), isTrue);
      expect(items.every((item) => item.checkedAt > 0), isTrue);
    });

    test('an empty list checks every service and each has a target', () async {
      final items = await probeServices(
        _route((_) => const ProbeResponse(200, '')),
        const [],
        timeout: const Duration(seconds: 3),
      );
      expect(items.map((item) => item.name), serviceProbeUrls.keys);
      for (final target in ServiceTarget.values) {
        expect(serviceProbeUrls, contains(target.id));
      }
    });
  });

  test('routeKeyOf lists what each group picks', () {
    expect(
      routeKeyOf({
        'Proxy': {'now': 'hk'},
        'hk': {'type': 'Shadowsocks'},
        'auto': {'now': 'jp'},
      }),
      'Proxy=hk\u0000auto=jp',
    );
  });

  group('connectionChainsTo', () {
    test('takes the newest connection to the host', () async {
      final chains = await connectionChainsTo(
        () async => {
          'connections': [
            {
              'metadata': {'host': 'ipinfo.io'},
              'chains': ['old'],
            },
            {
              'metadata': {'host': 'other.example'},
              'chains': ['x'],
            },
            {
              'metadata': {'host': 'ipinfo.io'},
              'chains': ['hk', 'Proxy'],
            },
          ],
        },
        'ipinfo.io',
      );
      expect(chains, ['hk', 'Proxy']);
    });

    test('is empty when nothing matches or the API fails', () async {
      expect(
        await connectionChainsTo(() async => {'connections': null}, 'a'),
        isEmpty,
      );
      expect(
        await connectionChainsTo(() async => {'connections': []}, 'a'),
        isEmpty,
      );
      expect(
        await connectionChainsTo(
          () async => throw const HttpException('down'),
          'a',
        ),
        isEmpty,
      );
    });
  });

  group('fetchProbe', () {
    late HttpServer server;
    final seen = <String>[];

    setUp(() async {
      seen.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        seen.add('${request.uri}');
        request.response
          ..statusCode = 200
          ..write('ip=10.0.0.1\nloc=NL\n');
        await request.response.close();
      });
    });

    tearDown(() => server.close(force: true));

    test('sends through the mixed inbound as an HTTP proxy', () async {
      var opened = false;
      final response = await fetchProbe(
        Uri.parse('http://probe.invalid/cdn-cgi/trace'),
        proxyPort: server.port,
        timeout: const Duration(seconds: 5),
        whileOpen: () async => opened = true,
      );

      expect(response.status, 200);
      expect(response.body, contains('loc=NL'));
      expect(response.delay, greaterThanOrEqualTo(0));
      expect(opened, isTrue);
      expect(seen.single, endsWith('/cdn-cgi/trace'));
    });

    test('goes straight out without a port', () async {
      final response = await fetchProbe(
        Uri.parse('http://127.0.0.1:${server.port}/x'),
        timeout: const Duration(seconds: 5),
      );
      expect(response.status, 200);
      expect(seen.single, '/x');
    });
  });
}
