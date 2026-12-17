import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/singbox/android_bridge.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/core/singbox/singbox_core_api.dart';
import 'package:mew_box/core/singbox/tailscale.dart';

const _endpoint = {
  'tag': 'ts',
  'backendState': 'Running',
  'authUrl': '',
  'networkName': 'example.net',
  'self': {
    'id': 'me',
    'name': 'phone',
    'addrs': ['100.64.0.1', 'fd7a::1', ''],
    'online': true,
  },
  'exitNode': 'r1',
  'peers': [
    {
      'id': 'r1',
      'name': 'router',
      'dnsName': 'router.example.net.',
      'os': 'linux',
      'addrs': ['100.64.0.2'],
      'online': true,
      'exitOption': true,
      'lastSeen': 1700000000,
      'keyExpiry': 0,
      'rx': 2048,
      'tx': 1024,
    },
    'not a peer',
  ],
};

final class _Host implements SingBoxTailnetHost {
  // ignore: close_sinks
  final updates = StreamController<List<MeshStatus>>.broadcast();
  final calls = <String>[];

  @override
  Stream<List<MeshStatus>> watch() => updates.stream;

  @override
  Future<void> setExitNode(String endpoint, String peer) async =>
      calls.add('exit $endpoint $peer');

  @override
  Future<void> logout(String endpoint) async => calls.add('logout $endpoint');

  @override
  Future<MeshPingResult> ping(
    String endpoint,
    String address,
    Duration timeout,
  ) async {
    calls.add('ping $endpoint $address ${timeout.inSeconds}');
    return const MeshPingResult(
      latency: Duration(milliseconds: 3),
      path: MeshPath.direct,
    );
  }
}

Matcher _failsWith(String code) =>
    throwsA(isA<CoreMethodException>().having((e) => e.code, 'code', code));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('libbox status mapping', () {
    test('backend states map onto the mesh states', () {
      expect(meshStateOf('NeedsLogin'), MeshState.needsLogin);
      expect(meshStateOf('NeedsMachineAuth'), MeshState.needsApproval);
      expect(meshStateOf('Running'), MeshState.running);
      expect(meshStateOf('Stopped'), MeshState.stopped);
      expect(meshStateOf('InUseOtherUser'), MeshState.failed);
      expect(meshStateOf('NoState'), MeshState.starting);
      expect(meshStateOf(null), MeshState.starting);
    });

    test('an endpoint keeps its node, peers and exit node', () {
      final [status] = meshStatusesOf([_endpoint, 'junk']);

      expect(status.endpoint, 'ts');
      expect(status.state, MeshState.running);
      expect(status.name, 'example.net');
      expect(status.login, isA<MeshLoginIdle>());
      expect(status.own?.name, 'phone');
      expect(status.own?.addrs, ['100.64.0.1', 'fd7a::1']);
      expect(status.exitNode, 'r1');
      expect(status.exitPeer?.name, 'router');
      final router = status.peers.single;
      expect(router.os, 'linux');
      expect(router.exitOption && router.online, isTrue);
      expect(router.lastSeen, 1700000000 * 1000);
      expect(router.keyExpiry, 0);
      expect((router.rx, router.tx), (2048, 1024));
      expect(status.onlineCount, 1);
    });

    test('a login link is ready once libbox reports it', () {
      final waiting = meshStatusOf({'backendState': 'NeedsLogin'});
      final ready = meshStatusOf({
        'backendState': 'NeedsLogin',
        'authUrl': 'https://login.tailscale.com/a/1',
      });

      expect(waiting.login, isA<MeshLoginFetching>());
      expect(waiting.loginUrl, isEmpty);
      expect(ready.loginUrl, 'https://login.tailscale.com/a/1');
      expect(ready.own, isNull);
      expect(ready.peers, isEmpty);
      expect(meshStatusesOf(null), isEmpty);
    });

    test('a ping names the path it took', () {
      final direct = meshPingOf({
        'latencyMs': 1.5,
        'direct': true,
        'endpoint': '1.2.3.4:41641',
      });
      final peer = meshPingOf({'latencyMs': 9, 'peerRelay': '100.64.0.9'});
      final relay = meshPingOf({'derpRegion': 'sin'});

      expect(direct.latency, const Duration(microseconds: 1500));
      expect((direct.path, direct.via), (MeshPath.direct, '1.2.3.4:41641'));
      expect((peer.path, peer.via), (MeshPath.peer, '100.64.0.9'));
      expect((relay.path, relay.via), (MeshPath.relay, 'sin'));
      expect(relay.latency, Duration.zero);
    });

    test('the config lists its tailscale endpoints', () {
      expect(
        findTailscaleEndpoints({
          'endpoints': [
            {'type': 'wireguard', 'tag': 'wg'},
            {'type': 'tailscale', 'tag': 'ts'},
            {'type': 'tailscale'},
          ],
        }),
        ['ts', ''],
      );
      expect(findTailscaleEndpoints({}), isEmpty);
      final config = buildSingBoxConfig(
        profile:
            '{"endpoints":[{"type":"tailscale","tag":"home"}],'
            '"outbounds":[{"type":"direct","tag":"direct"}]}',
        injection: const SingBoxInjection(
          clashApiPort: 9090,
          clashApiSecret: 's',
        ),
      );
      expect(config.tailscaleEndpoints, ['home']);
    });
  });

  group('Android bridge', () {
    const methods = MethodChannel(singBoxChannelName);
    const events = EventChannel(singBoxTailscaleChannelName);
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      messenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call);
        return switch (call.method) {
          'tailscalePing' => {'latencyMs': 4, 'direct': true},
          'tailscaleLogout' => throw PlatformException(
            code: 'singbox',
            message: 'tailscale logout: not running',
          ),
          _ => null,
        };
      });
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    test('commands carry the endpoint tag', () async {
      const bridge = SingBoxAndroidBridge();

      await bridge.setExitNode('ts', 'r1');
      final ping = await bridge.ping(
        'ts',
        '100.64.0.2',
        const Duration(seconds: 2),
      );

      expect(ping.latency, const Duration(milliseconds: 4));
      expect(calls.map((call) => call.method), [
        'tailscaleExitNode',
        'tailscalePing',
      ]);
      expect(calls[0].arguments, equals({'endpoint': 'ts', 'peer': 'r1'}));
      expect(
        calls[1].arguments,
        equals({'endpoint': 'ts', 'address': '100.64.0.2', 'timeoutMs': 2000}),
      );
      await expectLater(
        bridge.logout('ts'),
        throwsA(
          isA<MessageException>().having(
            (error) => error.message,
            'message',
            'tailscale logout: not running',
          ),
        ),
      );
    });

    test('the status stream decodes each update and its error', () async {
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(
          onListen: (_, sink) {
            sink.success([_endpoint]);
            sink.error(code: 'tailscale', message: 'subscribe failed');
          },
        ),
      );
      final seen = <Object>[];
      final done = Completer<void>();
      const SingBoxAndroidBridge().watch().listen(
        seen.add,
        onError: (Object error) {
          seen.add(error);
          if (!done.isCompleted) done.complete();
        },
      );
      await done.future;

      expect((seen.first as List<MeshStatus>).single.endpoint, 'ts');
      expect(
        seen.last,
        isA<MessageException>().having(
          (error) => error.message,
          'message',
          'subscribe failed',
        ),
      );
    });
  });

  group('SingBoxCoreApi', () {
    test('without a CommandClient every Tailscale call is unsupported', () {
      final api = SingBoxCoreApi();

      expect(api.watchTailnets(), emitsError(isA<CoreMethodException>()));
      expect(api.tailnetStatus('ts'), _failsWith('unsupported'));
      expect(api.setExitNode('ts', ''), _failsWith('unsupported'));
      expect(api.logoutTailnet('ts'), _failsWith('unsupported'));
      expect(
        api.pingPeer('ts', '100.64.0.2', timeout: Duration.zero),
        _failsWith('unsupported'),
      );
    });

    test(
      'keeps the last status of each endpoint and forwards commands',
      () async {
        final host = _Host();
        final api = SingBoxCoreApi()..tailnet = host;
        final first = api.watchTailnets().first;
        host.updates.add(meshStatusesOf([_endpoint]));
        await first;

        expect((await api.tailnetStatus('ts')).exitNode, 'r1');
        expect(api.tailnetStatus('other'), _failsWith('core_unavailable'));
        await api.setExitNode('ts', '');
        await api.logoutTailnet('ts');
        final ping = await api.pingPeer(
          'ts',
          '100.64.0.2',
          timeout: const Duration(seconds: 5),
        );
        expect(ping.path, MeshPath.direct);
        expect(host.calls, ['exit ts ', 'logout ts', 'ping ts 100.64.0.2 5']);

        api.detach();
        expect(api.tailnetStatus('ts'), _failsWith('core_unavailable'));
        await host.updates.close();
      },
    );
  });
}
