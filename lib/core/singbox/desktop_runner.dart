import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/file.dart';
import 'package:mew_box/core/desktop/model.dart' show createCoreSessionId;
import 'package:mew_box/core/desktop/process_probe.dart';
import 'package:path/path.dart' as p;

import 'elevated_policy.dart';

typedef SingBoxProcessStarter =
    Future<Process> Function(String executable, List<String> arguments);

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
  final Duration watchInterval;

  /// A setuid root sing-box: macOS, or Linux without the Helper.
  final Future<bool> Function()? _runsSetuid;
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
    ProcessLivenessProbe? alive,
    this.watchInterval = const Duration(seconds: 2),
    Future<bool> Function()? runsSetuid,
    this.onExit,
  }) : reloadsBySignal = reloadsBySignal ?? !Platform.isWindows,
       _start = start ?? Process.start,
       _run = run ?? Process.run,
       _onLog = onLog,
       _elevation = elevation,
       _alive = alive ?? isProcessAlive,
       _runsSetuid = runsSetuid;

  String get configPath => p.join(workingDirectory, 'config.json');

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
    await _write(config);
    final elevation = _elevation;
    if (elevation != null &&
        singBoxNeedsElevation(config) &&
        await elevation.ready) {
      final session = createCoreSessionId();
      final pid = await elevation.start(
        sessionId: session,
        config: configPath,
        directory: workingDirectory,
      );
      await _watch(_elevated = _ElevatedRun(session, pid));
      return;
    }
    _setuid = await _runsSetuid?.call() ?? false;
    _refuseIfSetuid(config);
    final arguments = [
      'run',
      '-c',
      configPath,
      '-D',
      workingDirectory,
      '--disable-color',
    ];
    final process = await _start(executable, arguments);
    _process = process;
    process.stdout.listen((_) {});
    final errors = process.stderr.transform(utf8.decoder);
    errors.transform(const LineSplitter()).listen(_log);
    unawaited(process.exitCode.then((code) => _forget(process, code)));
  }

  void _log(String line) => _onLog?.call(line);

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
      return true;
    } on TimeoutException {
      process.kill(ProcessSignal.sigkill);
    }
    try {
      await process.exitCode.timeout(timeout);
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
    return true;
  }

  Future<void> _write(String config) async {
    await File(configPath).writeAsStringAtomically(config, private: true);
  }
}
