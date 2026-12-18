import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/desktop/helper_client.dart';
import 'package:mew_box/core/desktop/privilege.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/plugins/service.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:path/path.dart' as p;

import 'android_bridge.dart';
import 'backend.dart';
import 'config.dart';
import 'core_install.dart';
import 'desktop_runner.dart';
import 'engine.dart';
import 'singbox_core_api.dart';
import 'tailnet_api.dart';

/// The backend the app runs while sing-box is selected.
final singBoxBackend = _platformBackend();

SingBoxBackend _platformBackend() {
  final android = service;
  if (android != null) {
    singBoxCoreApi
      ..tailnet = const SingBoxAndroidBridge()
      ..hostLogsIssues = _always
      ..serviceProxyPort = _serviceProxyPort;
  } else {
    singBoxCoreApi
      ..tailnet = SingBoxApiTailnet(() => singBoxCoreApi.apiService)
      ..hostLogsIssues = _runnerLogsIssues;
  }
  return SingBoxBackend(
    engine: android != null
        ? const AndroidSingBoxEngine()
        : DesktopSingBoxEngine(_desktopRunner),
    api: singBoxCoreApi,
    runConfigPath: () => appPath.configFilePath,
    injection: _injection,
    prepare: android == null ? null : () => _syncAndroidState(android),
    androidService: android,
  );
}

SingBoxDesktopRunner? _runner;

bool _always() => true;

bool _runnerLogsIssues() {
  final runner = _runner;
  return runner != null && runner.isRunning && !runner.isElevated;
}

Future<SingBoxDesktopRunner> _desktopRunner() async {
  await _ensureSingBox();
  return _runner = SingBoxDesktopRunner(
    executable: appPath.singBoxPath,
    workingDirectory: await appPath.singBoxDirPath,
    elevation: system.hasHelperService
        ? HelperSingBoxElevation(helperClient)
        : null,
    runsSetuid: system.hasHelperService || system.isWindows
        ? null
        : corePrivilege.checkIsAdmin,
    setsAsideForeignState: system.isLinux && system.hasHelperService,
    onLog: _logSingBoxLine,
  );
}

/// What Android's CommandClient hands over, and a line with no level.
void _logSingBoxLine(String line) {
  final level = singBoxLineLevel(line);
  if (level == LogLevel.debug || level == LogLevel.info) return;
  commonPrint.log('sing-box: $line', logLevel: level ?? LogLevel.info);
}

/// A failed update keeps the sing-box that is there.
Future<void> _ensureSingBox() async {
  final installer = SingBoxCoreInstaller(executable: appPath.singBoxPath);
  try {
    if (await installer.ensure()) {
      commonPrint.log('sing-box $singBoxVersion installed');
    }
  } on Exception catch (error) {
    if (!await File(appPath.singBoxPath).exists()) rethrow;
    commonPrint.log(
      'sing-box $singBoxVersion not installed: $error',
      logLevel: LogLevel.warning,
    );
  }
}

/// A fresh Clash API port and secret for each app run, on desktop the port
/// of the `api` service Tailscale is reached by, the cache file in the
/// sing-box directory and, on Android, the TUN the VPN service opens.
Future<SingBoxInjection> _injection() async {
  final directory = await appPath.singBoxDirPath;
  await Directory(directory).create(recursive: true);
  return SingBoxInjection(
    clashApiPort: await pickLoopbackPort(),
    clashApiSecret: newClashApiSecret(),
    cacheFilePath: p.join(directory, 'cache.db'),
    localInbounds: system.isAndroid ? null : () => singBoxCoreApi.localInbounds,
    platformTun: system.isAndroid,
    findProcess: () =>
        globalState.container.read(appSettingProvider).trafficStatistics,
    apiServicePort: system.isAndroid ? null : await pickLoopbackPort(),
    hijackDns: () =>
        globalState.container.read(networkSettingProvider).tunDnsHijack,
  );
}

/// The port of the run the service reports, while it runs without the VPN.
int? _serviceProxyPort() {
  final run = globalState.container.read(androidServiceViewProvider).last;
  final options = run?.actual?.options;
  return options == null || options.enable ? null : options.port;
}

/// The VPN service reads its options from the shared state.
Future<void> _syncAndroidState(Service android) async {
  await globalState.container.read(vpnOptionsProvider.future);
  final error = await android.syncState(
    globalState.container.read(sharedStateProvider),
  );
  if (error.isNotEmpty) throw StateError(error);
}
