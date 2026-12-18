import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mew_box/core/singbox/android_bridge.dart';
import 'package:mew_box/core/singbox/desktop_runner.dart';
import 'package:mew_box/core/singbox/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Android', () {
    const channel = MethodChannel(singBoxChannelName);
    const engine = AndroidSingBoxEngine();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    var running = false;

    setUp(() {
      calls.clear();
      running = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'checkConfig') {
          throw PlatformException(
            code: 'unavailable',
            message: '此版本未包含 sing-box 内核',
          );
        }
        if (call.method == 'runningConfig') return running ? '{"a":1}' : null;
        return {'available': true, 'selected': true, 'running': running};
      });
    });

    tearDown(() {
      engine.onRunning = null;
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('follows the VPN service', () {
      expect(engine.followsVpnService, isTrue);
    });

    test('a bridge failure in check is the issue', () async {
      expect(await engine.check('{}'), '此版本未包含 sing-box 内核');
    });

    test('run hands the config over and answers whether it runs', () async {
      expect(await engine.run('{"a":1}'), isFalse);
      running = true;
      expect(await engine.run('{"a":2}'), isTrue);
      await engine.stop();

      expect(calls.map((call) => call.method), ['start', 'start', 'stop']);
      expect(calls.first.arguments, '{"a":1}');
    });

    test('the config a kept run runs comes back from the service', () async {
      expect(await engine.runningConfig(), isNull);
      running = true;
      expect(await engine.runningConfig(), '{"a":1}');
    });

    test('a service that cannot answer has no run kept', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'unavailable');
      });

      expect(await engine.runningConfig(), isNull);
    });

    test('the VPN service starting sing-box reaches the listener', () async {
      final seen = <bool>[];
      engine.onRunning = (running, reason) => seen.add(running);
      const status = MethodCall('status', {
        'available': true,
        'selected': true,
        'running': true,
      });

      await messenger.handlePlatformMessage(
        singBoxChannelName,
        const StandardMethodCodec().encodeMethodCall(status),
        null,
      );

      expect(seen, [true]);
    });
  });

  group('desktop', () {
    late Directory directory;
    late List<_FakeProcess> processes;
    late SingBoxDesktopRunner runner;
    late DesktopSingBoxEngine engine;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('mewbox_engine_test_');
      processes = [];
      runner = SingBoxDesktopRunner(
        executable: 'sing-box',
        workingDirectory: '${directory.path}/work',
        timeout: const Duration(milliseconds: 50),
        reloadsBySignal: true,
        start: (executable, arguments, {environment}) async {
          final process = _FakeProcess();
          processes.add(process);
          return process;
        },
      );
      engine = DesktopSingBoxEngine(() async => runner);
    });

    tearDown(() => directory.deleteSync(recursive: true));

    test('runs only while the app listens', () {
      expect(engine.followsVpnService, isFalse);
    });

    test('runs, reloads and stops the bundled binary', () async {
      expect(await engine.run('{}'), isTrue);
      expect(await engine.run('{"a":1}'), isTrue);

      expect(processes, hasLength(1));
      expect(processes.single.signals, [ProcessSignal.sighup]);

      await engine.stop();
      expect(runner.isRunning, isFalse);
    });

    test('reports sing-box exiting on its own', () async {
      final seen = <(bool, String?)>[];
      engine.onRunning = (running, reason) => seen.add((running, reason));
      await engine.run('{}');

      processes.single.exit(1);
      await pumpEventQueue();

      expect(seen, [(false, 'sing-box exited unexpectedly (exit code 1)')]);
    });

    test('reports sing-box the Helper ran exiting on its own', () async {
      var alive = true;
      final elevated = DesktopSingBoxEngine(
        () async => SingBoxDesktopRunner(
          executable: 'sing-box',
          workingDirectory: '${directory.path}/work',
          elevation: _Elevation(),
          alive: (_) async => alive,
          watchInterval: const Duration(milliseconds: 5),
        ),
      );
      final seen = <(bool, String?)>[];
      elevated.onRunning = (running, reason) => seen.add((running, reason));
      await elevated.run('{"inbounds":[{"type":"tun"}]}');

      alive = false;
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(seen, [
        (false, 'sing-box, run by the Helper, exited unexpectedly'),
      ]);
    });

    test('stop before any run makes no runner', () async {
      var made = false;
      final idle = DesktopSingBoxEngine(() async {
        made = true;
        return runner;
      });

      await idle.stop();

      expect(made, isFalse);
    });
  });
}

final class _Elevation implements SingBoxElevation {
  @override
  Future<bool> get ready async => true;

  @override
  Future<int> start({
    required String sessionId,
    required String config,
    required String directory,
  }) async => 7;

  @override
  Future<void> stop(String sessionId) async {}
}

class _FakeProcess implements Process {
  final List<ProcessSignal> signals = [];
  final _exit = Completer<int>();

  @override
  int get pid => 1;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  void exit(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
  }

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    signals.add(signal);
    if (signal == ProcessSignal.sigterm) exit(0);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}
