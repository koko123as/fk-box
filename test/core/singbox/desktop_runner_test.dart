import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/singbox/desktop_runner.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late List<List<String>> started;
  late List<_FakeProcess> processes;
  late bool exitsOnStop;
  late List<Map<String, String>?> environments;
  late bool alive;
  late Set<int> ownRuns;
  late List<(int, ProcessSignal)> killed;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('mewbox_singbox_test_');
    started = [];
    processes = [];
    exitsOnStop = true;
    environments = [];
    alive = true;
    ownRuns = {};
    killed = [];
  });

  tearDown(() => directory.deleteSync(recursive: true));

  SingBoxDesktopRunner runner({
    bool reloadsBySignal = true,
    SingBoxProcessRunner? run,
    void Function(String line)? onLog,
    SingBoxElevation? elevation,
    Future<bool> Function()? runsSetuid,
    bool setsAsideForeignState = false,
  }) {
    return SingBoxDesktopRunner(
      executable: 'sing-box',
      workingDirectory: '${directory.path}/work',
      timeout: const Duration(milliseconds: 50),
      reloadsBySignal: reloadsBySignal,
      start: (executable, arguments, {environment}) async {
        started.add([executable, ...arguments]);
        environments.add(environment);
        final process = _FakeProcess(
          pid: 100 + processes.length,
          exitsOn: exitsOnStop ? ProcessSignal.sigterm : null,
        );
        processes.add(process);
        return process;
      },
      run: run,
      onLog: onLog,
      elevation: elevation,
      runsSetuid: runsSetuid,
      setsAsideForeignState: setsAsideForeignState,
      isMacOS: false,
      alive: (_) async => alive,
      isOwnRun: (pid, executable, directory) async => ownRuns.contains(pid),
      killPid: (pid, signal) {
        killed.add((pid, signal));
        alive = false;
        return true;
      },
      watchInterval: const Duration(milliseconds: 5),
    );
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 30));

  const tunConfig = '{"inbounds":[{"type":"tun","tag":"tun-in"}]}';

  test('reads the level off each shape of a sing-box line', () {
    expect(
      singBoxLineLevel('+0800 2026-12-18 10:00:00 WARN inbound/mixed: x'),
      LogLevel.warning,
    );
    expect(
      singBoxLineLevel('ERROR [123 5ms] dial tcp: timeout'),
      LogLevel.error,
    );
    expect(singBoxLineLevel('FATAL[0000] start service: bad'), LogLevel.error);
    expect(singBoxLineLevel('INFO[0001] sing-box started'), LogLevel.info);
    expect(singBoxLineLevel('DEBUG router: match'), LogLevel.debug);
    expect(singBoxLineLevel('goroutine 1 [running]:'), isNull);
    expect(singBoxLineLevel('an INFO in the middle'), isNull);
  });

  test('only a config with a TUN inbound needs sing-box elevated', () {
    expect(singBoxNeedsElevation(tunConfig), isTrue);
    expect(singBoxNeedsElevation('{"inbounds":[{"type":"mixed"}]}'), isFalse);
    expect(singBoxNeedsElevation('{}'), isFalse);
    expect(singBoxNeedsElevation('not json'), isFalse);
  });

  test(
    'a TUN config runs through the elevation in the sing-box directory',
    () async {
      final elevation = _FakeElevation();
      final subject = runner(elevation: elevation);

      await subject.start(tunConfig);

      expect(started, isEmpty);
      expect(subject.isRunning, isTrue);
      expect(subject.isElevated, isTrue);
      expect(subject.pid, 4242);
      final run = elevation.started.single;
      expect(run.config, subject.configPath);
      expect(run.directory, '${directory.path}/work');
      expect(run.sessionId, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(File(subject.configPath).readAsStringSync(), tunConfig);

      expect(await subject.stop(), isTrue);
      expect(elevation.stopped, [run.sessionId]);
      expect(subject.isRunning, isFalse);
    },
  );

  test(
    'a TUN config runs as the user while the elevation is not ready',
    () async {
      final elevation = _FakeElevation()..isReady = false;
      final subject = runner(elevation: elevation);

      await subject.start(tunConfig);

      expect(elevation.started, isEmpty);
      expect(started, hasLength(1));
      expect(subject.isElevated, isFalse);
    },
  );

  test(
    'a config without TUN runs as the user beside a ready elevation',
    () async {
      final elevation = _FakeElevation();
      final subject = runner(elevation: elevation);

      await subject.start('{}');

      expect(elevation.started, isEmpty);
      expect(started, hasLength(1));
    },
  );

  test(
    'reload restarts an elevated run and moves off it without TUN',
    () async {
      final elevation = _FakeElevation();
      final subject = runner(elevation: elevation);
      await subject.start(tunConfig);

      await subject.reload(tunConfig);
      expect(elevation.started, hasLength(2));
      expect(elevation.stopped, [elevation.started.first.sessionId]);

      await subject.reload('{}');
      expect(elevation.stopped, hasLength(2));
      expect(started, hasLength(1));
      expect(subject.isElevated, isFalse);
    },
  );

  test(
    'a running process is restarted elevated when TUN is turned on',
    () async {
      final elevation = _FakeElevation();
      final subject = runner(elevation: elevation);
      await subject.start('{}');

      await subject.reload(tunConfig);

      expect(processes.single.signals, [ProcessSignal.sigterm]);
      expect(elevation.started, hasLength(1));
    },
  );

  test('an elevated stop the Helper refuses keeps the run and blocks the '
      'next start', () async {
    final elevation = _FakeElevation()..failStop = true;
    final subject = runner(elevation: elevation);
    await subject.start(tunConfig);

    expect(await subject.stop(), isFalse);
    expect(subject.isRunning, isTrue);
    await expectLater(
      subject.start(tunConfig),
      throwsA(
        isA<SingBoxException>().having(
          (error) => error.kind,
          'kind',
          SingBoxError.stopFailed,
        ),
      ),
    );
    expect(elevation.started, hasLength(1));
  });

  test('a run the Helper cannot stop but is gone counts as stopped', () async {
    final elevation = _FakeElevation()..failStop = true;
    final subject = runner(elevation: elevation);
    await subject.start(tunConfig);

    alive = false;
    expect(await subject.stop(), isTrue);
    expect(subject.isRunning, isFalse);
  });

  test(
    'an elevated run that ends on its own is forgotten and reported',
    () async {
      final exits = <int?>[];
      final elevation = _FakeElevation();
      final subject = runner(elevation: elevation)..onExit = exits.add;
      await subject.start(tunConfig);

      alive = false;
      await settle();

      expect(exits, [null]);
      expect(subject.isRunning, isFalse);
      expect(elevation.stopped, [elevation.started.single.sessionId]);
    },
  );

  test(
    'an elevated run stopped on request is not reported as an exit',
    () async {
      final exits = <int?>[];
      final subject = runner(elevation: _FakeElevation())..onExit = exits.add;
      await subject.start(tunConfig);

      await subject.stop();
      alive = false;
      await settle();

      expect(exits, isEmpty);
    },
  );

  test('an elevated pid the app cannot see is neither watched nor taken '
      'for stopped', () async {
    alive = false;
    final exits = <int?>[];
    final elevation = _FakeElevation()..failStop = true;
    final subject = runner(elevation: elevation)..onExit = exits.add;
    await subject.start(tunConfig);
    await settle();

    expect(exits, isEmpty);
    expect(await subject.stop(), isFalse);
    expect(subject.isRunning, isTrue);
  });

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
    expect(Directory('${directory.path}/work').listSync(), isEmpty);
  });

  test('checks running at once each read their own config', () async {
    final read = <String, String>{};
    Future<ProcessResult> run(String executable, List<String> arguments) async {
      await Future<void>.delayed(Duration.zero);
      final config = File(arguments[2]).readAsStringSync();
      read[config] = arguments[2];
      return ProcessResult(1, config == '{"b":2}' ? 1 : 0, '', 'bad b');
    }

    final subject = runner(run: run);
    final results = await Future.wait([
      subject.check('{"a":1}'),
      subject.check('{"b":2}'),
    ]);

    expect(results, [null, 'bad b']);
    expect(read.keys, unorderedEquals(['{"a":1}', '{"b":2}']));
    expect(read['{"a":1}'], isNot(read['{"b":2}']));
    expect(Directory('${directory.path}/work').listSync(), isEmpty);
  });

  test('check turns the failure into a message', () async {
    Future<ProcessResult> run(String executable, List<String> arguments) async {
      return ProcessResult(1, 1, '', '\x1B[31mFATAL\x1B[0m decode config\n');
    }

    final subject = runner(run: run);

    expect(await subject.check('{}'), 'FATAL decode config');
  });

  test('singBoxCheckMessage is empty when there is no output', () {
    expect(singBoxCheckMessage('\n  \n'), isEmpty);
  });

  test('the config sing-box runs is readable by its owner alone', () async {
    final subject = runner();
    await subject.start('{}');

    expect(File(subject.configPath).statSync().mode & 0x1ff, 0x180);
  }, testOn: 'linux || mac-os');

  test('the config is replaced whole, with no staging file left', () async {
    final subject = runner();
    await subject.start('{}');
    await subject.reload('{"b":2}');

    final work = Directory('${directory.path}/work');
    final names = work.listSync().map((entry) => entry.uri.pathSegments.last);
    expect(names, unorderedEquals(['config.json', 'run.json']));
    expect(File(subject.configPath).statSync().mode & 0x1ff, 0x180);
  }, testOn: 'linux || mac-os');

  test('a refused setuid config never reaches the disk', () async {
    final subject = runner(runsSetuid: () async => true);
    await subject.start('{}');
    await subject.stop();

    await expectLater(
      subject.start('{"outbounds":[{"type":"tor"}]}'),
      throwsA(isA<SingBoxException>()),
    );

    expect(File(subject.configPath).readAsStringSync(), '{}');
  });

  test('start records the run and a stop forgets it', () async {
    final subject = runner();
    await subject.start('{}');

    final record = File(subject.runRecordPath);
    expect(jsonDecode(record.readAsStringSync()), {'pid': 100});

    expect(await subject.stop(), isTrue);
    expect(record.existsSync(), isFalse);
  });

  test('a sing-box an earlier app left running is stopped first', () async {
    final subject = runner();
    File(subject.runRecordPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('{"pid":77}');
    ownRuns = {77};

    await subject.start('{}');

    expect(killed, [(77, ProcessSignal.sigterm)]);
    expect(started, hasLength(1));
    final record = jsonDecode(File(subject.runRecordPath).readAsStringSync());
    expect(record, {'pid': 100});
  });

  test('a recorded pid that no longer runs sing-box is left alone', () async {
    final subject = runner();
    File(subject.runRecordPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('{"pid":77}');

    await subject.start('{}');

    expect(killed, isEmpty);
    expect(started, hasLength(1));
  });

  test('a left sing-box that cannot be stopped blocks the start', () async {
    final subject = SingBoxDesktopRunner(
      executable: 'sing-box',
      workingDirectory: '${directory.path}/work',
      timeout: const Duration(milliseconds: 50),
      start: (executable, arguments, {environment}) =>
          throw StateError('started'),
      alive: (_) async => true,
      isOwnRun: (pid, executable, directory) async => true,
      killPid: (pid, signal) => true,
    );
    File(subject.runRecordPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('{"pid":77}');

    await expectLater(
      subject.start('{}'),
      throwsA(
        isA<SingBoxException>().having(
          (error) => error.kind,
          'kind',
          SingBoxError.stopFailed,
        ),
      ),
    );
  });

  test('an elevated run left behind is released through the Helper', () async {
    final elevation = _FakeElevation();
    final subject = runner(elevation: elevation);
    const session = '0123456789abcdef0123456789abcdef';
    File(subject.runRecordPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('{"pid":4242,"session":"$session"}');

    await subject.start(tunConfig);

    expect(elevation.stopped, [session]);
    expect(killed, isEmpty);
    final record = jsonDecode(File(subject.runRecordPath).readAsStringSync());
    final restarted = elevation.started.single.sessionId;
    expect(record, {'pid': 4242, 'session': restarted});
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

  group('a setuid sing-box', () {
    const tailnetConfig =
        '{"endpoints":[{"type":"tailscale","tag":"ts"},'
        '{"type":"tailscale","tag":"own","state_directory":"mine"}]}';

    Future<ProcessResult> ids(String executable, List<String> arguments) async {
      if (executable == 'id') {
        return ProcessResult(1, 0, arguments.single == '-u' ? '501' : '20', '');
      }
      return ProcessResult(1, 0, '0\n', '');
    }

    test('hands what it creates to the user and keeps its Tailscale state '
        'apart', () async {
      final subject = runner(run: ids, runsSetuid: () async => true);

      await subject.start(tailnetConfig);

      expect(environments.single, {'SUDO_UID': '501', 'SUDO_GID': '20'});
      final written = jsonDecode(File(subject.configPath).readAsStringSync());
      final endpoints = (written as Map)['endpoints'] as List;
      expect(endpoints.first['state_directory'], 'tailscale-elevated');
      expect(endpoints.last['state_directory'], 'mine');

      await subject.reload(tailnetConfig);
      expect(
        File(subject.configPath).readAsStringSync(),
        contains('tailscale-elevated'),
      );
    });

    test(
      'leaves an ordinary run its own state and sets root\'s aside',
      () async {
        final work = Directory('${directory.path}/work')..createSync();
        File('${work.path}/cache.db').writeAsStringSync('root');
        Directory('${work.path}/tailscale').createSync();
        final lines = <String>[];
        final subject = runner(
          run: ids,
          runsSetuid: () async => false,
          onLog: lines.add,
        );

        await subject.start(tailnetConfig);

        expect(environments.single, isNull);
        expect(File(subject.configPath).readAsStringSync(), tailnetConfig);
        expect(File('${work.path}/cache.db').existsSync(), isFalse);
        expect(Directory('${work.path}/tailscale').existsSync(), isFalse);
        expect(
          work.listSync().map((entry) => entry.path.split('/').last),
          containsAll([
            startsWith('cache.db.root-'),
            startsWith('tailscale.root-'),
          ]),
        );
        expect(lines, hasLength(2));
      },
    );
  });

  test('an ordinary run beside the Linux Helper sets root\'s state aside, '
      'not an elevated one', () async {
    final work = Directory('${directory.path}/work')..createSync();
    File('${work.path}/cache.db').writeAsStringSync('root');
    final elevation = _FakeElevation();
    Future<ProcessResult> owners(String executable, List<String> _) async =>
        ProcessResult(1, 0, executable == 'id' ? '1000' : '0', '');
    final subject = runner(
      run: owners,
      elevation: elevation,
      setsAsideForeignState: true,
    );

    await subject.start(tunConfig);
    expect(File('${work.path}/cache.db').existsSync(), isTrue);

    await subject.start('{}');
    expect(File('${work.path}/cache.db').existsSync(), isFalse);
    expect(
      work.listSync().map((entry) => entry.path.split('/').last),
      contains(startsWith('cache.db.root-')),
    );
  });

  test('a setuid sing-box is held to the elevated config policy', () async {
    const tor = '{"outbounds":[{"type":"tor"}]}';
    final subject = runner(runsSetuid: () async => true);

    await expectLater(
      subject.start(tor),
      throwsA(
        isA<SingBoxException>().having(
          (error) => error.kind,
          'kind',
          SingBoxError.insecureFeature,
        ),
      ),
    );
    expect(started, isEmpty);

    await subject.start('{}');
    await expectLater(
      subject.reload('{"log":{"output":"/etc/box.log"}}'),
      throwsA(
        isA<SingBoxException>().having(
          (error) => error.kind,
          'kind',
          SingBoxError.externalPath,
        ),
      ),
    );
    expect(processes.single.signals, isEmpty);
  });

  test('a sing-box run as the user is not held to it', () async {
    final subject = runner(runsSetuid: () async => false);

    await subject.start('{"outbounds":[{"type":"tor"}]}');

    expect(started, hasLength(1));
  });

  test('reload fails while sing-box is not running', () async {
    await expectLater(
      runner().reload('{}'),
      throwsA(
        isA<SingBoxException>().having(
          (e) => e.kind,
          'kind',
          SingBoxError.notRunning,
        ),
      ),
    );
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

  test(
    'a process that outlives the kill stays and blocks the next start',
    () async {
      exitsOnStop = false;
      final subject = runner();
      await subject.start('{}');

      expect(await subject.stop(), isFalse);
      expect(subject.isRunning, isTrue);
      await expectLater(subject.start('{}'), throwsA(isA<SingBoxException>()));
      expect(started, hasLength(1));
    },
  );

  test('a process that exits on its own is forgotten and reported', () async {
    final exits = <int?>[];
    final subject = runner()..onExit = exits.add;
    await subject.start('{}');

    processes.single.exit(1);
    await pumpEventQueue();

    expect(subject.isRunning, isFalse);
    expect(exits, [1]);
  });

  test('a process stopped on request is not reported as an exit', () async {
    final exits = <int?>[];
    final subject = runner()..onExit = exits.add;
    await subject.start('{}');

    await subject.stop();
    await pumpEventQueue();

    expect(exits, isEmpty);
  });
}

final class _FakeElevation implements SingBoxElevation {
  bool isReady = true;
  bool failStop = false;
  final started = <({String sessionId, String config, String directory})>[];
  final stopped = <String>[];

  @override
  Future<bool> get ready async => isReady;

  @override
  Future<int> start({
    required String sessionId,
    required String config,
    required String directory,
  }) async {
    started.add((sessionId: sessionId, config: config, directory: directory));
    return 4242;
  }

  @override
  Future<void> stop(String sessionId) async {
    stopped.add(sessionId);
    if (failStop) throw Exception('sessionMismatch');
  }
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
