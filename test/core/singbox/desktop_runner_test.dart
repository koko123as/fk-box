import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/singbox/desktop_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late List<List<String>> started;
  late List<_FakeProcess> processes;
  late bool exitsOnStop;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('mewbox_singbox_test_');
    started = [];
    processes = [];
    exitsOnStop = true;
  });

  tearDown(() => directory.deleteSync(recursive: true));

  SingBoxDesktopRunner runner({
    bool reloadsBySignal = true,
    SingBoxProcessRunner? run,
    void Function(String line)? onLog,
  }) {
    return SingBoxDesktopRunner(
      executable: 'sing-box',
      workingDirectory: '${directory.path}/work',
      timeout: const Duration(milliseconds: 50),
      reloadsBySignal: reloadsBySignal,
      start: (executable, arguments) async {
        started.add([executable, ...arguments]);
        final process = _FakeProcess(
          pid: 100 + processes.length,
          exitsOn: exitsOnStop ? ProcessSignal.sigterm : null,
        );
        processes.add(process);
        return process;
      },
      run: run,
      onLog: onLog,
    );
  }

  test('check passes a temporary config to sing-box check', () async {
    final checked = <String>[];
    Future<ProcessResult> run(String executable, List<String> arguments) async {
      checked.addAll([executable, ...arguments.take(2)]);
      checked.add(File(arguments[2]).readAsStringSync());
      return ProcessResult(1, 0, '', '');
    }

    final subject = runner(run: run);

    expect(await subject.check('{"a":1}'), isNull);
    expect(checked, ['sing-box', 'check', '-c', '{"a":1}']);
    expect(File('${directory.path}/work/check.json').existsSync(), isFalse);
  });

  test('check turns the failure into a message', () async {
    Future<ProcessResult> run(String executable, List<String> arguments) async {
      return ProcessResult(1, 1, '', '\x1B[31mFATAL\x1B[0m decode config\n');
    }

    final subject = runner(run: run);

    expect(await subject.check('{}'), '配置检查失败：FATAL decode config');
  });

  test('singBoxCheckMessage falls back when there is no output', () {
    expect(singBoxCheckMessage('\n  \n'), '配置检查失败');
  });

  test('start writes the config and runs sing-box with it', () async {
    final lines = <String>[];
    final subject = runner(onLog: lines.add);

    await subject.start('{"log":{}}');
    processes.single.emitError('started\n');
    await pumpEventQueue();

    expect(subject.isRunning, isTrue);
    expect(subject.pid, 100);
    expect(File(subject.configPath).readAsStringSync(), '{"log":{}}');
    expect(started.single, [
      'sing-box',
      'run',
      '-c',
      subject.configPath,
      '-D',
      '${directory.path}/work',
      '--disable-color',
    ]);
    expect(lines, ['started']);
  });

  test('reload rewrites the config and sends SIGHUP', () async {
    final subject = runner();
    await subject.start('{}');

    await subject.reload('{"b":2}');

    expect(processes.single.signals, [ProcessSignal.sighup]);
    expect(File(subject.configPath).readAsStringSync(), '{"b":2}');
  });

  test('reload restarts sing-box where there is no SIGHUP', () async {
    final subject = runner(reloadsBySignal: false);
    await subject.start('{}');

    await subject.reload('{"b":2}');

    expect(processes, hasLength(2));
    expect(processes.first.signals, [ProcessSignal.sigterm]);
    expect(subject.pid, 101);
  });

  test('reload fails while sing-box is not running', () async {
    await expectLater(runner().reload('{}'), throwsA(isA<MessageException>()));
  });

  test('stop ends the process with SIGTERM', () async {
    final subject = runner();
    await subject.start('{}');

    expect(await subject.stop(), isTrue);
    expect(subject.isRunning, isFalse);
    expect(await subject.stop(), isTrue);
  });

  test('stop kills a process that ignores SIGTERM', () async {
    exitsOnStop = false;
    final subject = runner();
    await subject.start('{}');
    processes.single.exitsOn = ProcessSignal.sigkill;

    expect(await subject.stop(), isTrue);
    expect(processes.single.signals, [
      ProcessSignal.sigterm,
      ProcessSignal.sigkill,
    ]);
  });

  test('stop reports a process that outlives the kill', () async {
    exitsOnStop = false;
    final subject = runner();
    await subject.start('{}');

    expect(await subject.stop(), isFalse);
  });

  test('a process that exits on its own is forgotten and reported', () async {
    final exits = <int>[];
    final subject = runner()..onExit = exits.add;
    await subject.start('{}');

    processes.single.exit(1);
    await pumpEventQueue();

    expect(subject.isRunning, isFalse);
    expect(exits, [1]);
  });

  test('a process stopped on request is not reported as an exit', () async {
    final exits = <int>[];
    final subject = runner()..onExit = exits.add;
    await subject.start('{}');

    await subject.stop();
    await pumpEventQueue();

    expect(exits, isEmpty);
  });
}

class _FakeProcess implements Process {
  @override
  final int pid;

  ProcessSignal? exitsOn;
  final List<ProcessSignal> signals = [];
  final _exit = Completer<int>();
  final _stderr = StreamController<List<int>>();

  _FakeProcess({required this.pid, this.exitsOn});

  @override
  Future<int> get exitCode => _exit.future;

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => _stderr.stream;

  void emitError(String text) => _stderr.add(utf8.encode(text));

  void exit(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
    unawaited(_stderr.close());
  }

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    signals.add(signal);
    if (signal == exitsOn) exit(0);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}
