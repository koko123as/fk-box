import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mew_box/common/constant.dart';
import 'package:mew_box/core/desktop/helper_client.dart';
import 'package:flutter_test/flutter_test.dart';

const _sessionId = '0123456789abcdef0123456789abcdef';
const _directory = '/data/MewBox/sing-box';
const _config = '/data/MewBox/sing-box/config.json';
const _coreSha256 =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  test(
    'start returns a Helper lease identity with matching session and PID',
    () async {
      final adapter = _ResponseAdapter((options) {
        expect(options.path, endsWith('/start'));
        expect(options.data, {
          'sessionId': _sessionId,
          'config': _config,
          'directory': _directory,
        });
        return _jsonResponse({'sessionId': _sessionId, 'pid': 6456});
      });
      final client = _client(adapter);

      final response = await client.start(
        sessionId: _sessionId,
        config: _config,
        directory: _directory,
      );

      expect(response.pid, 6456);
      expect(response.sessionId, _sessionId);
    },
  );

  test('start waits longer than a ping for the Helper to answer', () async {
    Duration? receiveTimeout;
    final client = _client(
      _ResponseAdapter((options) {
        receiveTimeout = options.receiveTimeout;
        return _jsonResponse({'sessionId': _sessionId, 'pid': 6456});
      }),
    );

    await client.start(
      sessionId: _sessionId,
      config: _config,
      directory: _directory,
    );

    expect(receiveTimeout, HelperClient.startTimeout);
    expect(receiveTimeout, greaterThan(const Duration(seconds: 2)));
  });

  test('start surfaces the OS error the Helper attaches', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => _jsonResponse({
          'code': 'processLaunchFailed',
          'message': 'spawn failed (os error 577)',
          'details': {'osError': 577},
        }, statusCode: 500),
      ),
    );

    await expectLater(
      client.start(
        sessionId: _sessionId,
        config: _config,
        directory: _directory,
      ),
      throwsA(
        isA<HelperException>()
            .having((error) => error.code, 'code', 'processLaunchFailed')
            .having((error) => error.details, 'details', {'osError': 577}),
      ),
    );
  });

  test('start rejects a response for another session', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => _jsonResponse({
          'sessionId': 'fedcba9876543210fedcba9876543210',
          'pid': 6456,
        }),
      ),
    );

    await expectLater(
      client.start(
        sessionId: _sessionId,
        config: _config,
        directory: _directory,
      ),
      throwsA(
        isA<HelperException>().having(
          (error) => error.code,
          'code',
          'invalidResponse',
        ),
      ),
    );
  });

  test('stop waits out the Helper exit budget before giving up', () async {
    Duration? receiveTimeout;
    final client = _client(
      _ResponseAdapter((options) {
        receiveTimeout = options.receiveTimeout;
        return _jsonResponse({'sessionId': _sessionId, 'stopped': true});
      }),
    );

    await client.stop(_sessionId);

    expect(receiveTimeout, HelperClient.stopTimeout);
    expect(receiveTimeout, greaterThan(const Duration(milliseconds: 4500)));
  });

  test('stop accepts a matching confirmed response', () async {
    final adapter = _ResponseAdapter((options) {
      expect(options.path, endsWith('/stop'));
      expect(options.data, {'sessionId': _sessionId});
      return _jsonResponse({'sessionId': _sessionId, 'stopped': true});
    });
    final client = _client(adapter);

    await expectLater(client.stop(_sessionId), completes);
  });

  test('stop rejects an unknown unconfirmed reason', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => _jsonResponse({
          'sessionId': _sessionId,
          'stopped': false,
          'reason': 'unknown',
        }),
      ),
    );

    await expectLater(
      client.stop(_sessionId),
      throwsA(
        isA<HelperException>().having(
          (error) => error.code,
          'code',
          'invalidResponse',
        ),
      ),
    );
  });

  test('session mismatch is typed and never reported as stopped', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => _jsonResponse({
          'sessionId': _sessionId,
          'stopped': false,
          'reason': 'sessionMismatch',
        }, statusCode: 409),
      ),
    );

    await expectLater(
      client.stop(_sessionId),
      throwsA(
        isA<HelperException>()
            .having((error) => error.code, 'code', 'sessionMismatch')
            .having((error) => error.details, 'details', isNull)
            .having(
              (error) => error.toString(),
              'toString',
              isNot(contains(_sessionId)),
            ),
      ),
    );
  });

  test('ping requires protocol 6 and the expected Helper path', () async {
    final adapter = _ResponseAdapter((options) {
      expect(options.queryParameters, {'coreSha256': _coreSha256});
      return ResponseBody.fromString(
        r'C:\Program Files\MewBox\MewBoxHelperService.exe',
        200,
        headers: {
          helperProtocolVersionHeader: [helperProtocolVersion],
          Headers.contentTypeHeader: ['text/plain'],
        },
      );
    });
    final client = _client(
      adapter,
      expectedHelperPath: () =>
          r'C:\Program Files\MewBox\MewBoxHelperService.exe',
    );

    expect(await client.readiness(), HelperReadiness.ready);
  });

  group('a Windows helper copy under Program Files', () {
    late Directory directory;
    late String packaged;
    late String installed;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('helper_copy');
      packaged = '${directory.path}${Platform.pathSeparator}packaged.exe';
      installed = '${directory.path}${Platform.pathSeparator}installed.exe';
    });

    tearDown(() => directory.deleteSync(recursive: true));

    Future<HelperReadiness> readinessWith(String installedBytes) {
      File(packaged).writeAsStringSync('helper v2');
      File(installed).writeAsStringSync(installedBytes);
      final adapter = _ResponseAdapter(
        (_) => ResponseBody.fromString(
          installed,
          200,
          headers: {
            helperProtocolVersionHeader: [helperProtocolVersion],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      );
      return HelperClient(
        dio: Dio()..httpClientAdapter = adapter,
        baseUrl: 'http://127.0.0.1:47890',
        expectedHelperPath: () => installed,
        packagedHelperPath: () => packaged,
        readCoreSha256: () async => _coreSha256,
      ).readiness();
    }

    test('is ready while it holds the packaged helper', () async {
      expect(await readinessWith('helper v2'), HelperReadiness.ready);
    });

    test('is not ready once the package carries a newer helper', () async {
      expect(await readinessWith('helper v1'), HelperReadiness.notReady);
    });

    test('is not ready when the copy cannot be read', () async {
      final client = HelperClient(
        dio: Dio()
          ..httpClientAdapter = _ResponseAdapter(
            (_) => ResponseBody.fromString(
              installed,
              200,
              headers: {
                helperProtocolVersionHeader: [helperProtocolVersion],
                Headers.contentTypeHeader: ['text/plain'],
              },
            ),
          ),
        baseUrl: 'http://127.0.0.1:47890',
        expectedHelperPath: () => installed,
        packagedHelperPath: () => packaged,
        readCoreSha256: () async => _coreSha256,
      );
      File(packaged).writeAsStringSync('helper v2');

      expect(await client.readiness(), HelperReadiness.notReady);
    });
  });

  test('ping rejects repeated protocol version headers', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => ResponseBody.fromString(
          r'C:\Helper.exe',
          HttpStatus.ok,
          headers: {
            helperProtocolVersionHeader: [helperProtocolVersion, '5'],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      ),
    );

    expect(await client.readiness(), HelperReadiness.notReady);
  });

  test('connection refusal reports a not-ready Helper', () async {
    final client = _client(
      _ResponseAdapter(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      ),
    );

    expect(await client.readiness(), HelperReadiness.notReady);
  });

  test('ping rejects a Helper with the wrong protocol', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => ResponseBody.fromString(
          r'C:\Helper.exe',
          HttpStatus.ok,
          headers: {
            helperProtocolVersionHeader: ['5'],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      ),
    );

    expect(await client.readiness(), HelperReadiness.notReady);
  });

  test('ping rejects a Helper at the wrong path', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => ResponseBody.fromString(
          r'C:\OtherHelper.exe',
          HttpStatus.ok,
          headers: {
            helperProtocolVersionHeader: [helperProtocolVersion],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      ),
    );

    expect(await client.readiness(), HelperReadiness.notReady);
  });

  test(
    'ping rejects a Helper built for another Core without hashing',
    () async {
      final client = _client(
        _ResponseAdapter(
          (_) => _jsonResponse({
            'code': 'coreSha256Mismatch',
            'message': 'Core SHA256 mismatch',
          }, statusCode: HttpStatus.conflict),
        ),
      );

      expect(await client.readiness(), HelperReadiness.notReady);
    },
  );

  test(
    'ping reports a not-ready Helper when the Core is inaccessible',
    () async {
      final client = _client(
        _ResponseAdapter(
          (_) => ResponseBody.fromString(
            'Core executable not found',
            HttpStatus.conflict,
            headers: {
              helperProtocolVersionHeader: [helperProtocolVersion],
              Headers.contentTypeHeader: ['text/plain'],
            },
          ),
        ),
      );

      expect(await client.readiness(), HelperReadiness.notReady);
    },
  );

  test(
    'ping reports notReady for a conflict with an unknown protocol',
    () async {
      final client = _client(
        _ResponseAdapter(
          (_) => ResponseBody.fromString(
            'unrecognized conflict body',
            HttpStatus.conflict,
            headers: {
              helperProtocolVersionHeader: ['5'],
              Headers.contentTypeHeader: ['text/plain'],
            },
          ),
        ),
      );

      expect(await client.readiness(), HelperReadiness.notReady);
    },
  );

  test('missing manifest never probes the Helper', () async {
    final adapter = _ResponseAdapter(
      (_) => throw StateError('ping should not be sent'),
    );
    final client = _client(adapter, readCoreSha256: () async => '');

    expect(await client.readiness(), HelperReadiness.manifestMissing);
    expect(adapter.requestCount, 0);
  });

  test(
    'a manifest read that never returns times out and can be retried',
    () async {
      var reads = 0;
      final adapter = _ResponseAdapter(
        (_) => ResponseBody.fromString(
          r'C:\Helper.exe',
          HttpStatus.ok,
          headers: {
            helperProtocolVersionHeader: [helperProtocolVersion],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      );
      final client = _client(
        adapter,
        readCoreSha256: () async {
          reads++;
          return reads == 1 ? Completer<String>().future : _coreSha256;
        },
      );

      expect(
        await client.readiness(
          timeout: const Duration(milliseconds: 50),
          logFailure: false,
        ),
        HelperReadiness.notReady,
      );
      expect(adapter.requestCount, 0);
      expect(
        await client.readiness(timeout: const Duration(seconds: 2)),
        HelperReadiness.ready,
      );
      expect(reads, 2);
    },
    timeout: const Timeout(Duration(seconds: 3)),
  );

  test('readiness times out while waiting for a ping response', () async {
    final adapter = _ResponseAdapter((_) => Completer<ResponseBody>().future);
    final client = _client(adapter);

    expect(
      await client.readiness(
        timeout: const Duration(milliseconds: 50),
        logFailure: false,
      ),
      HelperReadiness.notReady,
    );
    expect(adapter.requestCount, 1);
  }, timeout: const Timeout(Duration(seconds: 3)));

  test('an expired readiness read does not send a late ping', () async {
    final reading = Completer<String>();
    final adapter = _ResponseAdapter(
      (_) => throw StateError('ping should not be sent'),
    );
    final client = _client(adapter, readCoreSha256: () => reading.future);

    expect(
      await client.readiness(
        timeout: const Duration(milliseconds: 50),
        logFailure: false,
      ),
      HelperReadiness.notReady,
    );
    reading.complete(_coreSha256);
    await pumpEventQueue();
    expect(adapter.requestCount, 0);
  }, timeout: const Timeout(Duration(seconds: 3)));

  test('the bundled manifest SHA is read only once across probes', () async {
    var reads = 0;
    final client = _client(
      _ResponseAdapter(
        (_) => ResponseBody.fromString(
          r'C:\Helper.exe',
          HttpStatus.ok,
          headers: {
            helperProtocolVersionHeader: [helperProtocolVersion],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      ),
      readCoreSha256: () async {
        reads++;
        return _coreSha256;
      },
    );

    expect(await client.readiness(), HelperReadiness.ready);
    expect(await client.readiness(), HelperReadiness.ready);
    expect(reads, 1);
  });

  test('an unreadable manifest is retried on the next probe', () async {
    var reads = 0;
    final client = _client(
      _ResponseAdapter(
        (_) => ResponseBody.fromString(
          r'C:\Helper.exe',
          HttpStatus.ok,
          headers: {
            helperProtocolVersionHeader: [helperProtocolVersion],
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      ),
      readCoreSha256: () async {
        reads++;
        return reads == 1 ? '' : _coreSha256;
      },
    );

    expect(await client.readiness(), HelperReadiness.manifestMissing);
    expect(await client.readiness(), HelperReadiness.ready);
    expect(reads, 2);
  });

  test('a throwing manifest read reports a missing manifest', () async {
    final adapter = _ResponseAdapter(
      (_) => throw StateError('ping should not be sent'),
    );
    final client = _client(
      adapter,
      readCoreSha256: () async => throw const FileSystemException('locked'),
    );

    expect(await client.readiness(), HelperReadiness.manifestMissing);
    expect(adapter.requestCount, 0);
  });

  test('an HTTP Helper response reports notReady', () async {
    final client = _client(
      _ResponseAdapter(
        (_) => ResponseBody.fromString('broken helper', HttpStatus.badGateway),
      ),
    );

    expect(await client.readiness(), HelperReadiness.notReady);
  });

  test('invalid session IDs are rejected before the request', () async {
    final adapter = _ResponseAdapter(
      (_) => _jsonResponse({'sessionId': _sessionId, 'pid': 1}),
    );
    final client = _client(adapter);

    await expectLater(
      client.start(sessionId: 'ABCDEF', config: _config, directory: _directory),
      throwsA(isA<HelperException>()),
    );
    expect(adapter.requestCount, 0);
  });
}

HelperClient _client(
  _ResponseAdapter adapter, {
  String Function()? expectedHelperPath,
  Future<String> Function()? readCoreSha256,
}) {
  final dio = Dio()..httpClientAdapter = adapter;
  return HelperClient(
    dio: dio,
    baseUrl: 'http://127.0.0.1:47890',
    expectedHelperPath: expectedHelperPath ?? () => r'C:\Helper.exe',
    readCoreSha256: readCoreSha256 ?? () async => _coreSha256,
  );
}

ResponseBody _jsonResponse(Map<String, Object?> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

final class _ResponseAdapter implements HttpClientAdapter {
  final FutureOr<ResponseBody> Function(RequestOptions options) response;
  int requestCount = 0;

  _ResponseAdapter(this.response);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    return response(options);
  }

  @override
  void close({bool force = false}) {}
}
