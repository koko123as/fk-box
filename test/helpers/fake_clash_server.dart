import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// One request the fake Clash API took, its path as sent (still escaped).
final class FakeClashRequest {
  final String method;
  final String path;
  final Map<String, String> query;
  final String? authorization;
  final Object? body;

  const FakeClashRequest({
    required this.method,
    required this.path,
    required this.query,
    required this.authorization,
    required this.body,
  });

  @override
  String toString() => '$method $path $query $body';
}

typedef FakeClashAnswer =
    FutureOr<({int status, Object? body})> Function(FakeClashRequest request);

typedef FakeClashSocket =
    FutureOr<void> Function(WebSocket socket, FakeClashRequest request);

/// A loopback HTTP and WebSocket server that answers like sing-box's Clash
/// API: a bearer secret, JSON bodies, 204 for a command and 404 otherwise.
final class FakeClashServer {
  final HttpServer _server;
  final String secret;
  final requests = <FakeClashRequest>[];
  final _answers = <String, FakeClashAnswer>{};
  final _sockets = <String, FakeClashSocket>{};

  FakeClashServer._(this._server, this.secret) {
    _server.listen(_handle);
  }

  static Future<FakeClashServer> start({String secret = 'secret'}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return FakeClashServer._(server, secret);
  }

  String get controller => '127.0.0.1:${_server.port}';

  void on(String method, String path, FakeClashAnswer answer) {
    _answers['$method $path'] = answer;
  }

  void json(String method, String path, Object? body, {int status = 200}) {
    on(method, path, (_) => (status: status, body: body));
  }

  void command(String method, String path) {
    on(method, path, (_) => (status: 204, body: null));
  }

  void socket(String path, FakeClashSocket handler) {
    _sockets[path] = handler;
  }

  Iterable<FakeClashRequest> sent(String method, String path) =>
      requests.where((r) => r.method == method && r.path == path);

  Future<void> _handle(HttpRequest request) async {
    final upgrade = WebSocketTransformer.isUpgradeRequest(request);
    final text = upgrade ? '' : await utf8.decodeStream(request);
    final record = FakeClashRequest(
      method: request.method,
      path: request.uri.path,
      query: request.uri.queryParameters,
      authorization: request.headers.value(HttpHeaders.authorizationHeader),
      body: text.isEmpty ? null : jsonDecode(text),
    );
    requests.add(record);
    final response = request.response;
    if (record.authorization != 'Bearer $secret') {
      response.statusCode = 401;
      response.write(jsonEncode({'message': 'Unauthorized'}));
      await response.close();
      return;
    }
    final handler = _sockets[record.path];
    if (handler != null && upgrade) {
      await handler(await WebSocketTransformer.upgrade(request), record);
      return;
    }
    final answer = _answers['${record.method} ${record.path}'];
    final (:status, :body) = answer == null
        ? (status: 404, body: {'message': 'Resource not found'})
        : await answer(record);
    response.statusCode = status;
    if (body != null) {
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode(body));
    }
    await response.close();
  }

  Future<void> close() => _server.close(force: true);
}

/// Waits until [done] holds, failing past [timeout].
Future<void> eventually(
  bool Function() done, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('condition not met', timeout);
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
