import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/singbox/clash_api.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_clash_server.dart';

Matcher _failsWith(String code) =>
    throwsA(isA<CoreMethodException>().having((e) => e.code, 'code', code));

void main() {
  late FakeClashServer server;
  late SingBoxClashApi api;

  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    server = await FakeClashServer.start();
    api = SingBoxClashApi(controller: server.controller, secret: 'secret');
  });

  tearDown(() async {
    api.close();
    await server.close();
  });

  test('a call carries the secret as a bearer token', () async {
    server.json('GET', '/version', {'version': 'sing-box 1.14.9'});

    expect(await api.version(), 'sing-box 1.14.9');
    expect(server.requests.single.authorization, 'Bearer secret');
  });

  test('a wrong secret fails as unauthorized', () async {
    final wrong = SingBoxClashApi(
      controller: server.controller,
      secret: 'other',
    );
    addTearDown(wrong.close);

    await expectLater(wrong.version(), _failsWith('unauthorized'));
  });

  test('a Clash API out of reach fails as a Core out of reach', () async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    final gone = SingBoxClashApi(
      controller: '127.0.0.1:$port',
      secret: 'secret',
    );
    addTearDown(gone.close);

    await expectLater(gone.version(), _failsWith('core_unavailable'));
  });

  test('proxies keeps the order sing-box lists them in', () async {
    server.json('GET', '/proxies', {
      'proxies': {
        'GLOBAL': {'type': 'Fallback', 'now': 'Proxy'},
        'hk': {'type': 'Shadowsocks'},
        'Proxy': {
          'type': 'Selector',
          'now': 'hk',
          'all': ['hk'],
        },
      },
    });

    final proxies = await api.proxies();

    expect(proxies.keys, ['GLOBAL', 'hk', 'Proxy']);
    expect(proxies['Proxy']?['now'], 'hk');
  });

  test('select puts the pick to the group, its name escaped', () async {
    server.command('PUT', '/proxies/Proxy%20A%2FB');

    await api.select('Proxy A/B', 'hk');

    expect(server.requests.single.body, {'name': 'hk'});
  });

  test('a pick sing-box refuses fails with its message', () async {
    const refused = {'message': 'Must be a Selector'};
    server.json('PUT', '/proxies/auto', refused, status: 400);

    await expectLater(
      api.select('auto', 'hk'),
      throwsA(
        isA<CoreMethodException>()
            .having((e) => e.code, 'code', 'invalid_params')
            .having((e) => e.message, 'message', 'Must be a Selector'),
      ),
    );
  });

  test('delay sends the URL and timeout and reads milliseconds', () async {
    server.json('GET', '/proxies/hk/delay', {'delay': 123});

    final delay = await api.delay(
      'hk',
      url: 'https://cp.cloudflare.com',
      timeout: 2000,
    );

    expect(delay, 123);
    expect(server.requests.single.query, {
      'url': 'https://cp.cloudflare.com',
      'timeout': '2000',
    });
  });

  test('delay tells a timeout from a failure', () async {
    const timeout = {'message': 'Timeout'};
    const failure = {'message': 'An error occurred in the delay test'};
    server.json('GET', '/proxies/slow/delay', timeout, status: 504);
    server.json('GET', '/proxies/down/delay', failure, status: 503);

    await expectLater(api.delay('slow', timeout: 10), _failsWith('timeout'));
    await expectLater(
      api.delay('down', timeout: 10),
      _failsWith('unavailable'),
    );
  });

  test('an aborted delay test fails as cancelled', () async {
    final held = Completer<void>();
    server.on('GET', '/proxies/hk/delay', (_) async {
      await held.future;
      return (status: 200, body: {'delay': 1});
    });
    final abort = Completer<void>();

    final delay = api.delay('hk', timeout: 5000, abort: abort.future);
    await eventually(() => server.requests.isNotEmpty);
    abort.complete();

    await expectLater(delay, _failsWith('cancelled'));
  });

  test('group delay reads each member that answered', () async {
    server.json('GET', '/group/auto/delay', {'hk': 80, 'jp': 120});

    final delays = await api.groupDelay('auto', timeout: 3000);

    expect(delays, {'hk': 80, 'jp': 120});
    expect(server.requests.single.query, {'timeout': '3000'});
  });

  test('connections are closed one by one or all at once', () async {
    server.command('DELETE', '/connections/5b1c');
    server.command('DELETE', '/connections');

    await api.closeConnection('5b1c');
    await api.closeAllConnections();

    expect(server.requests.map((r) => '${r.method} ${r.path}'), [
      'DELETE /connections/5b1c',
      'DELETE /connections',
    ]);
  });

  test('the mode is read from and patched into configs', () async {
    server.json('GET', '/configs', {
      'mode': 'Rule',
      'mode-list': ['Rule', 'Global'],
    });
    server.command('PATCH', '/configs');

    expect((await api.configs())['mode-list'], ['Rule', 'Global']);
    await api.setMode('Global');

    expect(server.sent('PATCH', '/configs').single.body, {'mode': 'Global'});
  });

  test('the DNS cache and the fake-ip store flush separately', () async {
    server.command('POST', '/cache/dns/flush');
    server.command('POST', '/cache/fakeip/flush');

    await api.flushDnsCache();
    await api.flushFakeIp();

    expect(server.requests.map((r) => r.path), [
      '/cache/dns/flush',
      '/cache/fakeip/flush',
    ]);
  });

  test('watch reads one JSON value per WebSocket message', () async {
    final closed = Completer<void>();
    server.socket('/traffic', (socket, request) {
      socket.add(jsonEncode({'up': 1, 'down': 2}));
      socket.add(jsonEncode({'up': 3, 'down': 4}));
      socket.listen((_) {}, onDone: closed.complete);
    });

    final values = await api.watch(['traffic']).take(2).toList();

    expect(values, [
      {'up': 1, 'down': 2},
      {'up': 3, 'down': 4},
    ]);
    expect(server.requests.single.authorization, 'Bearer secret');
    await closed.future.timeout(const Duration(seconds: 5));
  });

  test('watch passes its query and ends when sing-box closes', () async {
    server.socket('/logs', (socket, request) async {
      socket.add(jsonEncode({'type': 'info', 'payload': 'hi'}));
      await socket.close();
    });

    final values = await api.watch(['logs'], query: {'level': 'warn'}).toList();

    expect(values, [
      {'type': 'info', 'payload': 'hi'},
    ]);
    expect(server.requests.single.query, {'level': 'warn'});
  });

  test('a long message decoded off the UI isolate keeps its place among '
      'short ones, and the watch ends after it', () async {
    final long = {
      'connections': [
        for (var i = 0; i < 2000; i++) {'id': 'connection-$i', 'upload': i},
      ],
    };
    final text = jsonEncode(long);
    expect(text.length, greaterThanOrEqualTo(clashOffloadChars));
    server.socket('/connections', (socket, request) async {
      socket
        ..add(jsonEncode({'n': 1}))
        ..add(text)
        ..add(jsonEncode({'n': 2}))
        ..add('{');
      await socket.close();
    });

    final values = <Object?>[];
    final errors = <Object>[];
    await api
        .watch(['connections'])
        .handleError(errors.add)
        .forEach(values.add);

    expect(values, [
      {'n': 1},
      long,
      {'n': 2},
    ]);
    expect(errors.single, isA<FormatException>());
  });

  test('a watch sing-box refuses fails as a Core out of reach', () async {
    final refused = SingBoxClashApi(
      controller: server.controller,
      secret: 'other',
    );
    addTearDown(refused.close);

    await expectLater(
      refused.watch(['memory']).toList(),
      _failsWith('core_unavailable'),
    );
  });

  test('an answer other than 2xx keeps its status', () {
    final error = clashApiError(404, '{"message":"Resource not found"}');

    expect(error.code, 'not_found');
    expect(error.message, 'Resource not found');
    expect(error.details, {'status': 404});
    expect(clashApiError(500, 'boom').message, 'boom');
  });
}
