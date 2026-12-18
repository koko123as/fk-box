import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/singbox/tailnet_api.dart';

/// The protobuf wire format, as sing-box's `api` service writes it.
final class _Proto {
  final _out = BytesBuilder();

  void _varint(int value) {
    var rest = value;
    while (rest >= 0x80) {
      _out.addByte(rest & 0x7f | 0x80);
      rest >>= 7;
    }
    _out.addByte(rest);
  }

  _Proto text(int field, String value) => bytes(field, utf8.encode(value));

  _Proto bytes(int field, List<int> value) {
    _varint(field << 3 | 2);
    _varint(value.length);
    _out.add(value);
    return this;
  }

  _Proto number(int field, int value) {
    _varint(field << 3);
    _varint(value);
    return this;
  }

  _Proto float64(int field, double value) {
    _varint(field << 3 | 1);
    _out.add(
      Uint8List(8)..buffer.asByteData().setFloat64(0, value, Endian.little),
    );
    return this;
  }

  _Proto message(int field, _Proto value) => bytes(field, value.done);

  Uint8List get done => _out.toBytes();
}

Uint8List _trailer(String text) {
  final body = latin1.encode(text);
  return Uint8List(5 + body.length)
    ..[0] = 0x80
    ..buffer.asByteData().setUint32(1, body.length)
    ..setRange(5, 5 + body.length, body);
}

_Proto _peer(String id, String name, String address, {bool exit = false}) =>
    _Proto()
        .text(1, name)
        .text(3, 'linux')
        .text(4, address)
        .number(5, 1)
        .number(7, exit ? 1 : 0)
        .number(9, 300)
        .text(12, id)
        .number(16, 1700000000);

Uint8List _update(String state, {bool withExit = false}) => _Proto()
    .message(
      1,
      _Proto()
          .text(1, 'ts')
          .text(2, state)
          .text(4, state == 'NeedsLogin' ? 'https://login.example/a' : '')
          .text(5, 'example.net')
          .message(7, _peer('me', 'desk', '100.64.0.1'))
          .message(
            8,
            _Proto()
                .number(1, 7)
                .message(5, _peer('r1', 'router', '100.64.0.2', exit: true))
                .message(5, _peer('p2', 'laptop', '100.64.0.3')),
          )
          .message(
            9,
            withExit ? _peer('r1', 'router', '100.64.0.2') : _Proto(),
          ),
    )
    .done;

void main() {
  // Another file in the shared test isolate may have installed the test
  // binding, whose HttpClient answers every request with 400.
  setUpAll(() => HttpOverrides.global = null);

  late HttpServer server;
  late List<(String, Map<String, String>, Uint8List)> requests;
  late Future<void> Function(HttpResponse response) reply;

  setUp(() async {
    requests = [];
    reply = (response) async => response.add(_trailer('grpc-status: 0\r\n'));
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = await request.fold<BytesBuilder>(
        BytesBuilder(),
        (builder, chunk) => builder..add(chunk),
      );
      requests.add((
        request.uri.path,
        {
          'authorization': request.headers.value('authorization') ?? '',
          'content-type': request.headers.value('content-type') ?? '',
        },
        body.toBytes(),
      ));
      request.response.headers.contentType = ContentType(
        'application',
        'grpc-web+proto',
      );
      await reply(request.response);
      await request.response.close();
    });
  });

  tearDown(() => server.close(force: true));

  SingBoxApiTailnet tailnet() => SingBoxApiTailnet(
    () => (controller: '127.0.0.1:${server.port}', secret: 'key'),
  );

  test('streams the status as the Android bridge maps it', () async {
    reply = (response) async {
      final first = grpcWebFrame(_update('NeedsLogin'));
      response.add(first.sublist(0, 3));
      await response.flush();
      response.add(first.sublist(3));
      response.add(grpcWebFrame(_update('Running', withExit: true)));
      response.add(_trailer('grpc-status: 0\r\n'));
    };

    final updates = await tailnet().watch().toList();

    expect(
      requests.single.$1,
      '/daemon.StartedService/SubscribeTailscaleStatus',
    );
    expect(requests.single.$2, {
      'authorization': 'Bearer key',
      'content-type': 'application/grpc-web+proto',
    });
    expect(requests.single.$3, [0, 0, 0, 0, 0]);
    expect(updates, hasLength(2));
    final login = updates.first.single;
    expect(login.endpoint, 'ts');
    expect(login.state, MeshState.needsLogin);
    expect(login.loginUrl, 'https://login.example/a');
    final running = updates.last.single;
    expect(running.state, MeshState.running);
    expect(running.name, 'example.net');
    expect(running.own?.name, 'desk');
    expect(running.exitNode, 'r1');
    expect(running.peers.map((peer) => peer.id), ['r1', 'p2']);
    final router = running.peers.first;
    expect(router.addrs, ['100.64.0.2']);
    expect(router.online, isTrue);
    expect(router.exitOption, isTrue);
    expect(router.rx, 300);
    expect(router.lastSeen, 1700000000 * 1000);
  });

  test('sets the exit node and logs out on the endpoint', () async {
    await tailnet().setExitNode('ts', 'r1');
    await tailnet().logout('ts');

    expect(requests.map((request) => request.$1), [
      '/daemon.StartedService/SetTailscaleExitNode',
      '/daemon.StartedService/TailscaleLogout',
    ]);
    expect(
      requests.first.$3,
      grpcWebFrame(_Proto().text(1, 'ts').text(2, 'r1').done),
    );
    expect(requests.last.$3, grpcWebFrame(_Proto().text(1, 'ts').done));
  });

  test('a failed call throws the message the trailer carries', () async {
    reply = (response) async => response.add(
      _trailer('grpc-status: 16\r\ngrpc-message: invalid%20authorization\r\n'),
    );

    await expectLater(
      tailnet().logout('ts'),
      throwsA(
        isA<MessageException>().having(
          (error) => error.message,
          'message',
          'invalid authorization',
        ),
      ),
    );
  });

  test('a status only in the headers fails the call too', () async {
    reply = (response) async {
      response.headers
        ..set('grpc-status', '14')
        ..set('grpc-message', 'not started');
    };

    await expectLater(
      tailnet().setExitNode('ts', ''),
      throwsA(isA<MessageException>()),
    );
  });

  test('a ping takes the first answer', () async {
    reply = (response) async {
      response.add(
        grpcWebFrame(
          _Proto()
              .float64(1, 12.5)
              .number(2, 1)
              .text(3, '192.0.2.1:41641')
              .done,
        ),
      );
      response.add(_trailer('grpc-status: 0\r\n'));
    };

    final result = await tailnet().ping(
      'ts',
      '100.64.0.2',
      const Duration(seconds: 5),
    );

    expect(
      requests.single.$3,
      grpcWebFrame(_Proto().text(1, 'ts').text(2, '100.64.0.2').done),
    );
    expect(result.latency, const Duration(microseconds: 12500));
    expect(result.path, MeshPath.direct);
    expect(result.via, '192.0.2.1:41641');
  });

  test('a ping error is thrown', () async {
    reply = (response) async {
      response.add(grpcWebFrame(_Proto().text(6, 'no route').done));
      response.add(_trailer('grpc-status: 0\r\n'));
    };

    await expectLater(
      tailnet().ping('ts', '100.64.0.9', const Duration(seconds: 5)),
      throwsA(isA<MessageException>()),
    );
  });

  test('frames split across chunks and trailers are read', () {
    final frames = GrpcWebFrames();
    final data = grpcWebFrame(Uint8List.fromList([1, 2, 3]));
    expect(frames.add(data.sublist(0, 4)), isEmpty);
    final read = frames.add([...data.sublist(4), ..._trailer('a: b\r\n')]);
    expect(read.map((frame) => frame.trailer), [false, true]);
    expect(read.first.data, [1, 2, 3]);
    expect(grpcWebTrailerOf(read.last.data), {'a': 'b'});
  });
}
