import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/exception.dart';
import 'package:path/path.dart' as p;

typedef SingBoxProcessStarter =
    Future<Process> Function(String executable, List<String> arguments);

typedef SingBoxProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

final _ansi = RegExp(r'\x1B\[[0-9;]*m');

/// sing-box prints the error last.
String singBoxCheckMessage(String output) {
  final lines = output
      .replaceAll(_ansi, '')
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty);
  if (lines.isEmpty) return '配置检查失败';
  return '配置检查失败：${lines.last}';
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

  /// Told the exit code when sing-box exits on its own, not when stopped.
  void Function(int exitCode)? onExit;
  Process? _process;

  SingBoxDesktopRunner({
    required this.executable,
    required this.workingDirectory,
    this.timeout = const Duration(seconds: 3),
    bool? reloadsBySignal,
    SingBoxProcessStarter? start,
    SingBoxProcessRunner? run,
    void Function(String line)? onLog,
    this.onExit,
  }) : reloadsBySignal = reloadsBySignal ?? !Platform.isWindows,
       _start = start ?? Process.start,
       _run = run ?? Process.run,
       _onLog = onLog;

  String get configPath => p.join(workingDirectory, 'config.json');

  bool get isRunning => _process != null;

  int? get pid => _process?.pid;

  /// Null when `sing-box check` accepts [config], otherwise why it does not.
  Future<String?> check(String config) async {
    await Directory(workingDirectory).create(recursive: true);
    final file = File(p.join(workingDirectory, 'check.json'));
    await file.writeAsString(config, flush: true);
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
    await stop();
    await _write(config);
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

  void _forget(Process process, int exitCode) {
    if (!identical(_process, process)) return;
    _process = null;
    onExit?.call(exitCode);
  }

  Future<void> reload(String config) async {
    final process = _process;
    if (process == null) {
      throw const MessageException('sing-box 未运行');
    }
    if (!reloadsBySignal) {
      return start(config);
    }
    await _write(config);
    process.kill(ProcessSignal.sighup);
  }

  Future<bool> stop() async {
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
      return false;
    }
  }

  Future<void> _write(String config) async {
    await Directory(workingDirectory).create(recursive: true);
    await File(configPath).writeAsString(config, flush: true);
  }
}
