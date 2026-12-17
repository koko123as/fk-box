import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';

const clashOffloadChars = 65536;

JsonMap clashObject(Object? value) =>
    value is JsonMap ? value : Map<String, Object?>.from(value as Map);

String _messageOf(String body) {
  try {
    final value = jsonDecode(body);
    if (value case {'message': final String message}) return message;
  } on FormatException {
    return body;
  }
  return body;
}

/// What a Clash API answer other than 2xx means to the app.
CoreMethodException clashApiError(int status, String body) {
  final code = switch (status) {
    400 => 'invalid_params',
    401 => 'unauthorized',
    404 => 'not_found',
    408 || 504 => 'timeout',
    503 => 'unavailable',
    _ => 'internal',
  };
  return CoreMethodException(
    code: code,
    message: _messageOf(body),
    details: {'status': status},
  );
}

CoreMethodException _unreachable(Object error) => CoreMethodException(
  code: 'core_unavailable',
  message: 'cannot reach the sing-box Clash API: $error',
);

/// sing-box's Clash API (`experimental.clash_api`) at the loopback address and
/// secret the config pipeline injected.
final class SingBoxClashApi {
  final String controller;
  final String secret;
  final HttpClient _client;
  final Uri _base;

  SingBoxClashApi({
    required this.controller,
    required this.secret,
    HttpClient? client,
  }) : _client = client ?? HttpClient(),
       _base = Uri.parse('http://$controller') {
    _client.findProxy = (_) => 'DIRECT';
  }

  String get _bearer => 'Bearer $secret';

  Uri _uri(List<String> path, [Map<String, String>? query]) => Uri(
    scheme: 'http',
    host: _base.host,
    port: _base.port,
    pathSegments: path,
    queryParameters: query == null || query.isEmpty ? null : query,
  );

  Future<Object?> _send(
    String method,
    List<String> path, {
    Map<String, String>? query,
    Object? body,
    Future<void>? abort,
  }) async {
    HttpClientRequest? pending;
    var aborted = false;
    void cancel() {
      aborted = true;
      pending?.abort(_cancelled);
    }

    unawaited(abort?.then((_) => cancel(), onError: (Object _) {}));
    final int status;
    final String text;
    try {
      final request = await _client.openUrl(method, _uri(path, query));
      if (aborted) throw _cancelled;
      pending = request;
      request.headers.set(HttpHeaders.authorizationHeader, _bearer);
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close();
      status = response.statusCode;
      text = await utf8.decodeStream(response);
    } on CoreMethodException {
      rethrow;
    } on IOException catch (error) {
      throw _unreachable(error);
    } finally {
      pending = null;
    }
    if (status < 200 || status >= 300) {
      throw clashApiError(status, text);
    }
    return text.trim().isEmpty ? null : jsonDecode(text);
  }

  static const _cancelled = CoreMethodException(
    code: 'cancelled',
    message: 'cancelled',
  );

  Future<String> version() async {
    final body = clashObject(await _send('GET', ['version']));
    return body['version'] as String? ?? '';
  }

  /// Every outbound and endpoint by tag, GLOBAL first, as `GET /proxies`
  /// lists them.
  Future<Map<String, JsonMap>> proxies() async {
    final body = clashObject(await _send('GET', ['proxies']));
    final proxies = clashObject(body['proxies']);
    return {
      for (final MapEntry(:key, :value) in proxies.entries)
        key: clashObject(value),
    };
  }

  /// Only a selector takes a pick; anything else answers 400.
  Future<void> select(String group, String proxy) =>
      _send('PUT', ['proxies', group], body: {'name': proxy});

  /// Milliseconds. sing-box answers 504 past [timeout], which it reads as an
  /// int16, and 503 for a failure, and tests with its default URL when [url]
  /// is plain `http://`.
  Future<int> delay(
    String proxy, {
    String? url,
    required int timeout,
    Future<void>? abort,
  }) async {
    final query = {'url': ?url, 'timeout': '$timeout'};
    final path = ['proxies', proxy, 'delay'];
    final answer = await _send('GET', path, query: query, abort: abort);
    return clashObject(answer)['delay'] as int;
  }

  /// The members that answered, by tag. A urltest group runs its own test and
  /// URL; a selector tests each member with [url].
  Future<Map<String, int>> groupDelay(
    String group, {
    String? url,
    required int timeout,
  }) async {
    final query = {'url': ?url, 'timeout': '$timeout'};
    final path = ['group', group, 'delay'];
    final answer = await _send('GET', path, query: query);
    final body = clashObject(answer);
    return {
      for (final MapEntry(:key, :value) in body.entries) key: value as int,
    };
  }

  /// `connections`, `uploadTotal`, `downloadTotal` and `memory`.
  Future<JsonMap> connections() async =>
      clashObject(await _send('GET', ['connections']));

  Future<void> closeConnection(String id) =>
      _send('DELETE', ['connections', id]);

  /// Also resets the network, as sing-box does for this call.
  Future<void> closeAllConnections() => _send('DELETE', ['connections']);

  /// `mode`, `mode-list` and `log-level`; the ports are always 0.
  Future<JsonMap> configs() async =>
      clashObject(await _send('GET', ['configs']));

  /// sing-box takes a mode from its list, matched case-insensitively, and
  /// ignores the rest of the body.
  Future<void> setMode(String mode) =>
      _send('PATCH', ['configs'], body: {'mode': mode});

  Future<void> flushDnsCache() => _send('POST', ['cache', 'dns', 'flush']);

  /// Drops every fake-ip mapping, which breaks connections made through one.
  Future<void> flushFakeIp() => _send('POST', ['cache', 'fakeip', 'flush']);

  /// The JSON values sing-box writes to the WebSocket at [path], one per
  /// message. Listening connects, pausing stops reading and cancelling closes
  /// the socket.
  Stream<Object?> watch(List<String> path, {Map<String, String>? query}) {
    WebSocket? socket;
    StreamSubscription<Object?>? messages;
    var cancelled = false;
    late final StreamController<Object?> controller;
    Future<void>? decoding;

    void emit(Object? value) {
      if (!cancelled && !controller.isClosed) controller.add(value);
    }

    void fail(FormatException error) {
      if (!cancelled && !controller.isClosed) controller.addError(error);
    }

    void onMessage(Object? message) {
      final text = message as String;
      final pending = decoding;
      if (pending == null && text.length < clashOffloadChars) {
        try {
          emit(jsonDecode(text));
        } on FormatException catch (error) {
          fail(error);
        }
        return;
      }
      late final Future<void> step;
      step = (pending ?? Future<void>.value()).then((_) async {
        try {
          emit(
            text.length < clashOffloadChars
                ? jsonDecode(text)
                : await _decodeOff(text),
          );
        } on FormatException catch (error) {
          fail(error);
        } finally {
          if (identical(decoding, step)) decoding = null;
        }
      });
      decoding = step;
    }

    void onDone() {
      final pending = decoding;
      if (pending == null) {
        unawaited(controller.close());
      } else {
        unawaited(pending.then((_) => controller.close()));
      }
    }

    Future<void> connect() async {
      try {
        final connected = await WebSocket.connect(
          _uri(path, query).replace(scheme: 'ws').toString(),
          headers: {HttpHeaders.authorizationHeader: _bearer},
          customClient: _client,
        );
        if (cancelled) {
          await connected.close();
          return;
        }
        socket = connected;
        messages = connected.listen(
          onMessage,
          onError: controller.addError,
          onDone: onDone,
        );
      } on Exception catch (error) {
        controller.addError(_unreachable(error));
        await controller.close();
      }
    }

    controller = StreamController<Object?>(
      onListen: connect,
      onPause: () => messages?.pause(),
      onResume: () => messages?.resume(),
      onCancel: () async {
        cancelled = true;
        await messages?.cancel();
        await socket?.close();
      },
    );
    return controller.stream;
  }

  void close() => _client.close(force: true);
}

Future<Object?> _decodeOff(String text) => Isolate.run(() => jsonDecode(text));
