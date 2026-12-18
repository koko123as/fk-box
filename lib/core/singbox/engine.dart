import 'package:flutter/services.dart';
import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/common/exception.dart';

import 'android_bridge.dart';
import 'desktop_runner.dart';

/// Told when sing-box starts or stops without being asked to: the VPN service
/// starting or stopping on Android, the process exiting on desktop. [reason]
/// says why a run ended, when it ended on its own.
typedef SingBoxRunningListener = void Function(bool running, String? reason);

/// Runs sing-box on one platform for the sing-box backend.
abstract interface class SingBoxEngine {
  /// Android runs sing-box only while the VPN service runs, so it takes each
  /// config as it comes; desktop runs it only while the app listens.
  bool get followsVpnService;

  /// Null when sing-box accepts [config], otherwise why it does not.
  Future<String?> check(String config);

  /// True once sing-box runs [config]. On Android it is false until the VPN
  /// service opens its tunnel, which then starts sing-box with [config].
  Future<bool> run(String config);

  Future<void> stop();

  /// The config a sing-box run that outlived the app's last session runs,
  /// null when none runs. Only the Android VPN service keeps a run past it.
  Future<String?> runningConfig();

  set onRunning(SingBoxRunningListener? listener);
}

/// sing-box in the VPN service, through libbox: it takes the tunnel's file
/// descriptor from the service, so it runs while the VPN does.
final class AndroidSingBoxEngine implements SingBoxEngine {
  final SingBoxAndroidBridge _bridge;

  const AndroidSingBoxEngine([this._bridge = const SingBoxAndroidBridge()]);

  @override
  bool get followsVpnService => true;

  @override
  Future<String?> check(String config) async {
    try {
      return await _bridge.checkConfig(config);
    } on PlatformException catch (error) {
      return error.message ?? error.code;
    }
  }

  @override
  Future<bool> run(String config) async {
    final status = await _bridge.start(config);
    return status.running;
  }

  @override
  Future<void> stop() async {
    await _bridge.stop();
  }

  @override
  Future<String?> runningConfig() async {
    try {
      return await _bridge.runningConfig();
    } on Exception {
      return null;
    }
  }

  @override
  set onRunning(SingBoxRunningListener? listener) {
    _bridge.listen(
      listener == null ? null : (status) => listener(status.running, null),
    );
  }
}

/// The bundled sing-box binary, run as a child process.
final class DesktopSingBoxEngine implements SingBoxEngine {
  final Future<SingBoxDesktopRunner> Function() _makeRunner;
  Future<SingBoxDesktopRunner>? _runner;
  SingBoxRunningListener? _listener;

  DesktopSingBoxEngine(this._makeRunner);

  /// A runner that could not be made is made again at the next call.
  Future<SingBoxDesktopRunner> get _ready async {
    final making = _runner ??= _makeRunner();
    final SingBoxDesktopRunner runner;
    try {
      runner = await making;
    } catch (_) {
      if (identical(_runner, making)) _runner = null;
      rethrow;
    }
    runner.onExit = _onExit;
    return runner;
  }

  void _onExit(int? exitCode) {
    final l10n = currentAppLocalizations;
    _listener?.call(
      false,
      exitCode == null
          ? l10n.singBoxHelperExitedTip
          : l10n.singBoxExitedTip(exitCode),
    );
  }

  @override
  bool get followsVpnService => false;

  @override
  Future<String?> check(String config) async {
    final runner = await _ready;
    return runner.check(config);
  }

  @override
  Future<bool> run(String config) async {
    final runner = await _ready;
    if (runner.isRunning) {
      await runner.reload(config);
    } else {
      await runner.start(config);
    }
    return true;
  }

  @override
  Future<void> stop() async {
    final runner = _runner;
    if (runner == null) return;
    if (!await (await runner).stop()) {
      throw const SingBoxException(SingBoxError.stopFailed);
    }
  }

  @override
  Future<String?> runningConfig() async => null;

  @override
  set onRunning(SingBoxRunningListener? listener) => _listener = listener;
}
