import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/file.dart';
import 'package:mew_box/core/desktop/model.dart' show createCoreSessionId;
import 'package:mew_box/enum/enum.dart' show LogLevel;
import 'package:mew_box/core/desktop/process_probe.dart';
import 'package:path/path.dart' as p;

import 'setuid_state.dart';
import 'elevated_policy.dart';

typedef SingBoxProcessStarter =
    Future<Process> Function(
      String executable,
      List<String> arguments, {
      Map<String, String>? environment,
    });

typedef SingBoxProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

final _ansi = RegExp(r'\x1B\[[0-9;]*m');

final class _ElevatedRun {
  final String session;
  final int pid;
  bool visible = false;
  Timer? watch;

  _ElevatedRun(this.session, this.pid);
}

/// Runs sing-box elevated for a config with a TUN inbound.
abstract interface class SingBoxElevation {
  Future<bool> get ready;

  Future<int> start({
    required String sessionId,
    required String config,
    required String directory,
  });

  Future<void> stop(String sessionId);
}

bool singBoxNeedsElevation(String config) {
  final Object? value;
  try {
    value = jsonDecode(config);
  } on FormatException {
    return false;
  }
  final inbounds = value is Map ? value['inbounds'] : null;
  return inbounds is List &&
      inbounds.any((inbound) => inbound is Map && inbound['type'] == 'tun');
}

/// sing-box prints the error last; empty when it printed nothing.
String singBoxCheckMessage(String output) {
  final lines = output
      .replaceAll(_ansi, '')
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty);
  return lines.isEmpty ? '' : lines.last;
}

/// Runs the bundled sing-box binary on desktop the way the Core process is
/// run: one process at a time, stopped with SIGTERM and killed past [timeout].
final class SingBoxDesktopRunner {
  final String executable;
  final String workingDirectory;
  final Duration timeout;

  /// SIGHUP makes `sing-box run` reread its config; Windows has no SIGHUP.
  final bool reloadsBySignal;
  final SingBoxProcessStarter _start;
  final SingBoxProcessRunner _run;
  final void Function(String line)? _onLog;
  final SingBoxElevation? _elevation;
  final ProcessLivenessProbe _alive;
  final SingBoxRunProbe _isOwnRun;
  final bool Function(int pid, ProcessSignal signal) _killPid;
  final Duration watchInterval;

  /// Whether the sing-box binary runs as root on its own, setuid on macOS or
  /// on Linux without the Helper; null where that never happens.
  final Future<bool> Function()? _runsSetuid;

  /// An ordinary run beside a Helper whose hand-back never came, as when the
  /// Helper went with its Core or is gone, cannot open root's state either.
  final bool _setsAsideForeignState;
  final bool _isMacOS;
  var _setuid = false;

  /// Told the exit code when sing-box exits on its own; null for a Helper's.
  void Function(int? exitCode)? onExit;
  Process? _process;
  _ElevatedRun? _elevated;
  var _checks = 0;

  SingBoxDesktopRunner({
    required this.executable,
    required this.workingDirectory,
    this.timeout = const Duration(seconds: 3),
    bool? reloadsBySignal,
    SingBoxProcessStarter? start,
    SingBoxProcessRunner? run,
    void Function(String line)? onLog,
    SingBoxElevation? elevation,
    Future<bool> Function()? runsSetuid,
    bool setsAsideForeignState = false,
    bool? isMacOS,
    ProcessLivenessProbe? alive,
    SingBoxRunProbe? isOwnRun,
    bool Function(int pid, ProcessSignal signal)? killPid,
    this.watchInterval = const Duration(seconds: 2),
    this.onExit,
  }) : reloadsBySignal = reloadsBySignal ?? !Platform.isWindows,
       _start = start ?? Process.start,
       _run = run ?? Process.run,
       _onLog = onLog,
       _elevation = elevation,
       _runsSetuid = runsSetuid,
       _setsAsideForeignState = setsAsideForeignState,
       _isMacOS = isMacOS ?? Platform.isMacOS,
       _alive = alive ?? isProcessAlive,
       _isOwnRun = isOwnRun ?? isSingBoxRun,
       _killPid = killPid ?? Process.killPid;

  String get configPath => p.join(workingDirectory, 'config.json');

  String get runRecordPath => p.join(workingDirectory, 'run.json');

  bool get isRunning => _process != null || _elevated != null;

  bool get isElevated => _elevated != null;

  int? get pid => _process?.pid ?? _elevated?.pid;

  /// Null when `sing-box check` accepts [config], otherwise why it does not.
  Future<String?> check(String config) async {
    await Directory(workingDirectory).create(recursive: true);
    final file = File(p.join(workingDirectory, 'check-${_checks++}.json'));
    await file.writeAsStringAtomically(config, private: true);
    try {
      final arguments = ['check', '-c', file.path, '-D', workingDirectory];
      final result = await _run(executable, arguments);
      if (result.exitCode == 0) return null;
      return singBoxCheckMessage('${result.stdout}\n${result.stderr}');
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> start(String config) async {
    if (!await stop()) throw const SingBoxException(SingBoxError.stopFailed);
    await _releaseLeftRun();
    final elevation = await _elevationFor(config);
    if (elevation == null) {
      _setuid = await _runsSetuid?.call() ?? false;
      // The policy resolves paths against the run directory as it is on disk.
      await Directory(workingDirectory).create(recursive: true);
      _refuseIfSetuid(config);
      if ((_runsSetuid != null || _setsAsideForeignState) && !_setuid) {
        await _setAsideForeignState();
      }
    } else {
      _setuid = false;
    }
    await _write(config);
    if (elevation != null) {
      final session = createCoreSessionId();
      final pid = await elevation.start(
        sessionId: session,
        config: configPath,
        directory: workingDirectory,
      );
      final run = _elevated = _ElevatedRun(session, pid);
      await _recordRun(pid, session: session);
      await _watch(run);
      return;
    }
    final arguments = [
      'run',
      '-c',
      configPath,
      '-D',
      workingDirectory,
      '--disable-color',
    ];
    final process = await _start(
      executable,
      arguments,
      environment: _setuid ? await setuidOwnerEnvironment(_run) : null,
    );
    _process = process;
    await _recordRun(process.pid);
    process.stdout.listen((_) {});
    final errors = process.stderr.transform(utf8.decoder);
    errors.transform(const LineSplitter()).listen(_log);
    unawaited(process.exitCode.then((code) => _forget(process, code)));
  }

  void _log(String line) => _onLog?.call(line);

  Future<SingBoxElevation?> _elevationFor(String config) async {
    final elevation = _elevation;
    if (elevation == null || !singBoxNeedsElevation(config)) return null;
    return await elevation.ready ? elevation : null;
  }

  Future<void> _recordRun(int pid, {String? session}) async {
    final run = {'pid': pid, if (session != null) 'session': session};
    final record = File(runRecordPath);
    try {
      await record.writeAsStringAtomically(jsonEncode(run), private: true);
    } on FileSystemException catch (error) {
      _log('the run record could not be written: $error');
    }
  }

  Future<void> _forgetRun() async {
    try {
      await File(runRecordPath).delete();
    } on FileSystemException {
      return;
    }
  }

  /// A sing-box outlives an app that crashed, holding the TUN and ports.
  Future<void> _releaseLeftRun() async {
    final Object? run;
    try {
      run = jsonDecode(await File(runRecordPath).readAsString());
    } on FileSystemException {
      return;
    } on FormatException {
      return _forgetRun();
    }
    final pid = run is Map ? run['pid'] : null;
    final session = run is Map ? run['session'] : null;
    if (session is String) {
      try {
        await _elevation?.stop(session);
      } on Exception catch (error) {
        _log('the Helper could not stop the sing-box left running: $error');
      }
    } else if (pid is int &&
        await _isOwnRun(pid, executable, workingDirectory) &&
        !await _terminate(pid)) {
      throw const SingBoxException(SingBoxError.stopFailed);
    }
    await _forgetRun();
  }

  Future<bool> _terminate(int pid) async {
    _killPid(pid, ProcessSignal.sigterm);
    if (await _exitsWithin(pid)) return true;
    _killPid(pid, ProcessSignal.sigkill);
    return _exitsWithin(pid);
  }

  Future<bool> _exitsWithin(int pid) async {
    final deadline = DateTime.now().add(timeout);
    while (await _alive(pid)) {
      if (DateTime.now().isAfter(deadline)) return false;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    return true;
  }

  void _refuseIfSetuid(String config) {
    if (!_setuid) return;
    final Object? value;
    try {
      value = jsonDecode(config);
    } on FormatException {
      return;
    }
    if (value is! Map<String, Object?>) return;
    final violation = elevatedConfigViolation(value, workingDirectory);
    if (violation != null) throw violation;
  }

  /// The Helper reaps a run that ends on its own unannounced; a pid the app
  /// cannot see, as under `hidepid`, goes unwatched.
  Future<void> _watch(_ElevatedRun run) async {
    if (!await _alive(run.pid)) return;
    run.visible = true;
    var probing = false;
    run.watch = Timer.periodic(watchInterval, (_) async {
      if (probing) return;
      probing = true;
      try {
        if (await _alive(run.pid) || !identical(_elevated, run)) return;
        run.watch?.cancel();
        _elevated = null;
        await _forgetRun();
        onExit?.call(null);
        await _elevation?.stop(run.session);
      } on Exception catch (error) {
        _log('the Helper could not release the ended sing-box: $error');
      } finally {
        probing = false;
      }
    });
  }

  void _forget(Process process, int exitCode) {
    if (!identical(_process, process)) return;
    _process = null;
    unawaited(_forgetRun());
    onExit?.call(exitCode);
  }

  Future<void> reload(String config) async {
    final process = _process;
    if (process == null && _elevated == null) {
      throw const SingBoxException(SingBoxError.notRunning);
    }
    final elevates = _elevation != null && singBoxNeedsElevation(config);
    if (process == null || !reloadsBySignal || elevates) {
      return start(config);
    }
    _refuseIfSetuid(config);
    await _write(config);
    process.kill(ProcessSignal.sighup);
  }

  Future<bool> stop() async {
    final elevated = _elevated;
    if (elevated != null) return _stopElevated(elevated);
    final process = _process;
    if (process == null) return true;
    _process = null;
    process.kill();
    try {
      await process.exitCode.timeout(timeout);
      await _forgetRun();
      return true;
    } on TimeoutException {
      process.kill(ProcessSignal.sigkill);
    }
    try {
      await process.exitCode.timeout(timeout);
      await _forgetRun();
      return true;
    } on TimeoutException {
      _process ??= process;
      return false;
    }
  }

  Future<bool> _stopElevated(_ElevatedRun elevated) async {
    elevated.watch?.cancel();
    try {
      await _elevation!.stop(elevated.session);
    } on Exception catch (error) {
      if (!elevated.visible || await _alive(elevated.pid)) {
        _log('the Helper could not stop sing-box: $error');
        if (identical(_elevated, elevated)) await _watch(elevated);
        return false;
      }
    }
    if (identical(_elevated, elevated)) _elevated = null;
    await _forgetRun();
    return true;
  }

  Future<void> _write(String config) async {
    await File(configPath).writeAsStringAtomically(
      _setuid ? withSetuidState(config) : config,
      private: true,
    );
  }

  Future<void> _setAsideForeignState() async {
    await Directory(workingDirectory).create(recursive: true);
    final moved = await setAsideForeignState(
      workingDirectory,
      _run,
      isMacOS: _isMacOS,
    );
    for (final path in moved) {
      _log('set aside $path, written by a setuid sing-box');
    }
  }
}

final _linePrefix = RegExp(
  r'^[-+\d :.]*(TRACE|DEBUG|INFO|WARN|ERROR|FATAL|PANIC)(?:\[\d+\])? ',
);

/// The level sing-box writes at the head of a line with colors off, after
/// its timestamp when it has one; null for anything else it prints.
LogLevel? singBoxLineLevel(String line) {
  return switch (_linePrefix.firstMatch(line)?.group(1)) {
    'TRACE' || 'DEBUG' => LogLevel.debug,
    'INFO' => LogLevel.info,
    'WARN' => LogLevel.warning,
    'ERROR' || 'FATAL' || 'PANIC' => LogLevel.error,
    _ => null,
  };
}
