import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/api/dto.dart';

import 'tailscale.dart';

const _service = 'daemon.StartedService';

/// The loopback address and secret of the `api` service a desktop run gets.
typedef SingBoxApiTarget = ({String controller, String secret});

/// The Tailscale calls of sing-box's `api` service
/// (`daemon/started_service.proto` in sing-box 1.14), spoken as gRPC-Web over
/// HTTP/1.1, which the service accepts beside native gRPC. Every message is
/// decoded into the maps the Android bridge hands over, so both read through
/// [meshStatusesOf].
final class SingBoxApiTailnet implements SingBoxTailnetHost {
  final SingBoxApiTarget? Function() _target;
  final HttpClient Function() _client;

  SingBoxApiTailnet(this._target, {HttpClient Function()? client})
    : _client = client ?? HttpClient.new;

  @override
  Stream<List<MeshStatus>> watch() {
    late final StreamController<List<MeshStatus>> controller;
    HttpClient? client;
    controller = StreamController(
      onListen: () {
        final http = client = _client();
        unawaited(
          _call(http, 'SubscribeTailscaleStatus', Uint8List(0), (message) {
            controller.add(meshStatusesOf(tailnetUpdateOf(message)));
            return true;
          }).catchError(controller.addError).whenComplete(() {
            http.close(force: true);
            if (!controller.isClosed) unawaited(controller.close());
          }),
        );
      },
      onCancel: () => client?.close(force: true),
    );
    return controller.stream;
  }

  @override
  Future<void> setExitNode(String endpoint, String peer) => _unary(
    'SetTailscaleExitNode',
    _ProtoWriter()
      ..text(1, endpoint)
      ..text(2, peer),
  );

  @override
  Future<void> logout(String endpoint) =>
      _unary('TailscaleLogout', _ProtoWriter()..text(1, endpoint));

  @override
  Future<MeshPingResult> ping(
    String endpoint,
    String address,
    Duration timeout,
  ) async {
    final client = _client();
    Map<String, Object?>? answer;
    try {
      await _call(
        client,
        'StartTailscalePing',
        (_ProtoWriter()
              ..text(1, endpoint)
              ..text(2, address))
            .bytes,
        (message) {
          answer = tailnetPingOf(message);
          return false;
        },
      ).timeout(timeout);
    } on TimeoutException {
      throw MessageException(currentAppLocalizations.tailscalePingTimeoutTip);
    } finally {
      client.close(force: true);
    }
    final result =
        answer ??
        (throw MessageException(
          currentAppLocalizations.tailscalePingFailedTip,
        ));
    if (result['error'] case final String error when error.isNotEmpty) {
      throw MessageException(error);
    }
    return meshPingOf(result);
  }

  Future<void> _unary(String method, _ProtoWriter request) async {
    final client = _client();
    try {
      await _call(client, method, request.bytes, (_) => false);
    } finally {
      client.close(force: true);
    }
  }

  /// Hands each message to [onMessage] until it returns false or the stream
  /// ends, then throws what the trailer reports unless it is OK.
  Future<void> _call(
    HttpClient client,
    String method,
    Uint8List request,
    bool Function(Uint8List message) onMessage,
  ) async {
    final target = _target();
    if (target == null) {
      throw MessageException(currentAppLocalizations.memoryCoreNotRunning);
    }
    client.findProxy = (_) => 'DIRECT';
    final HttpClientResponse response;
    try {
      final http = await client.postUrl(
        Uri.parse('http://${target.controller}/$_service/$method'),
      );
      http.headers
        ..set(HttpHeaders.contentTypeHeader, 'application/grpc-web+proto')
        ..set('x-grpc-web', '1')
        ..set(HttpHeaders.authorizationHeader, 'Bearer ${target.secret}');
      http.add(grpcWebFrame(request));
      response = await http.close();
    } on IOException catch (error) {
      throw MessageException('cannot reach the sing-box API service: $error');
    }
    _checkStatus(
      response.headers.value('grpc-status'),
      () => response.headers.value('grpc-message'),
    );
    if (response.statusCode != HttpStatus.ok) {
      throw MessageException('sing-box API service: ${response.statusCode}');
    }
    final frames = GrpcWebFrames();
    await for (final chunk in response) {
      for (final frame in frames.add(chunk)) {
        if (frame.trailer) {
          final trailer = grpcWebTrailerOf(frame.data);
          _checkStatus(trailer['grpc-status'], () => trailer['grpc-message']);
          return;
        }
        if (!onMessage(frame.data)) return;
      }
    }
  }
}

void _checkStatus(String? status, String? Function() message) {
  if (status == null || status == '0') return;
  final text = Uri.decodeComponent(message() ?? '');
  throw MessageException(text.isEmpty ? 'gRPC status $status' : text);
}

Uint8List grpcWebFrame(Uint8List message) {
  final frame = Uint8List(5 + message.length);
  ByteData.sublistView(frame).setUint32(1, message.length);
  frame.setRange(5, frame.length, message);
  return frame;
}

typedef GrpcWebFrame = ({bool trailer, Uint8List data});

/// Splits a gRPC-Web body into its frames as its chunks arrive.
final class GrpcWebFrames {
  final _pending = BytesBuilder(copy: false);

  List<GrpcWebFrame> add(List<int> chunk) {
    _pending.add(chunk);
    var bytes = _pending.takeBytes();
    final frames = <GrpcWebFrame>[];
    while (bytes.length >= 5) {
      final length = ByteData.sublistView(bytes).getUint32(1);
      if (bytes.length < 5 + length) break;
      frames.add((
        trailer: bytes[0] & 0x80 != 0,
        data: Uint8List.sublistView(bytes, 5, 5 + length),
      ));
      bytes = Uint8List.sublistView(bytes, 5 + length);
    }
    _pending.add(bytes);
    return frames;
  }
}

Map<String, String> grpcWebTrailerOf(Uint8List data) => {
  for (final line in latin1.decode(data).split('\r\n'))
    if (line.indexOf(':') case final at when at > 0)
      line.substring(0, at).trim().toLowerCase(): line.substring(at + 1).trim(),
};

/// A `TailscaleStatusUpdate` as the list of endpoint maps the Android bridge
/// sends.
List<Map<String, Object?>> tailnetUpdateOf(Uint8List message) => [
  for (final field in _ProtoReader(message).fields)
    if (field.number == 1) _endpointOf(field.bytes),
];

Map<String, Object?> _endpointOf(Uint8List message) {
  final endpoint = <String, Object?>{};
  final peers = <Map<String, Object?>>[];
  for (final field in _ProtoReader(message).fields) {
    switch (field.number) {
      case 1:
        endpoint['tag'] = field.text;
      case 2:
        endpoint['backendState'] = field.text;
      case 4:
        endpoint['authUrl'] = field.text;
      case 5:
        endpoint['networkName'] = field.text;
      case 7:
        endpoint['self'] = _peerOf(field.bytes);
      case 8:
        for (final member in _ProtoReader(field.bytes).fields) {
          if (member.number == 5) peers.add(_peerOf(member.bytes));
        }
      case 9:
        endpoint['exitNode'] = _peerOf(field.bytes)['id'];
    }
  }
  return endpoint..['peers'] = peers;
}

Map<String, Object?> _peerOf(Uint8List message) {
  final peer = <String, Object?>{};
  final addrs = <String>[];
  for (final field in _ProtoReader(message).fields) {
    switch (field.number) {
      case 1:
        peer['name'] = field.text;
      case 2:
        peer['dnsName'] = field.text;
      case 3:
        peer['os'] = field.text;
      case 4:
        addrs.add(field.text);
      case 5:
        peer['online'] = field.value != 0;
      case 7:
        peer['exitOption'] = field.value != 0;
      case 9:
        peer['rx'] = field.value;
      case 10:
        peer['tx'] = field.value;
      case 11:
        peer['keyExpiry'] = field.value;
      case 12:
        peer['id'] = field.text;
      case 13:
        peer['expired'] = field.value != 0;
      case 16:
        peer['lastSeen'] = field.value;
    }
  }
  return peer..['addrs'] = addrs;
}

/// A `TailscalePingResponse` as the map the Android bridge sends, with its
/// `error` kept.
Map<String, Object?> tailnetPingOf(Uint8List message) {
  final result = <String, Object?>{};
  for (final field in _ProtoReader(message).fields) {
    switch (field.number) {
      case 1:
        result['latencyMs'] = field.float64;
      case 2:
        result['direct'] = field.value != 0;
      case 3:
        result['endpoint'] = field.text;
      case 5:
        result['derpRegion'] = field.text;
      case 6:
        result['error'] = field.text;
      case 7:
        result['peerRelay'] = field.text;
    }
  }
  return result;
}

final class _ProtoField {
  final int number;
  final int value;
  final Uint8List bytes;

  const _ProtoField(this.number, this.value, this.bytes);

  String get text => utf8.decode(bytes, allowMalformed: true);

  double get float64 => bytes.length == 8
      ? ByteData.sublistView(bytes).getFloat64(0, Endian.little)
      : 0;
}

/// Reads the protobuf wire format, which is all the replies use: varints,
/// fixed 64-bit numbers and length-delimited fields.
final class _ProtoReader {
  final Uint8List _data;
  var _at = 0;

  _ProtoReader(this._data);

  Iterable<_ProtoField> get fields sync* {
    while (_at < _data.length) {
      final key = _varint();
      final number = key >> 3;
      switch (key & 7) {
        case 0:
          yield _ProtoField(number, _varint(), Uint8List(0));
        case 1:
          final bytes = Uint8List.sublistView(_data, _at, _at + 8);
          _at += 8;
          yield _ProtoField(number, 0, bytes);
        case 2:
          final length = _varint();
          final bytes = Uint8List.sublistView(_data, _at, _at + length);
          _at += length;
          yield _ProtoField(number, 0, bytes);
        case 5:
          _at += 4;
        default:
          throw const FormatException('unsupported protobuf wire type');
      }
    }
  }

  int _varint() {
    var result = 0;
    var shift = 0;
    while (true) {
      final byte = _data[_at++];
      result |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return result;
      shift += 7;
    }
  }
}

final class _ProtoWriter {
  final _out = BytesBuilder();

  void text(int number, String value) {
    if (value.isEmpty) return;
    final bytes = utf8.encode(value);
    _varint(number << 3 | 2);
    _varint(bytes.length);
    _out.add(bytes);
  }

  void _varint(int value) {
    var rest = value;
    while (rest >= 0x80) {
      _out.addByte(rest & 0x7f | 0x80);
      rest >>= 7;
    }
    _out.addByte(rest);
  }

  Uint8List get bytes => _out.toBytes();
}
