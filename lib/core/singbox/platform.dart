import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/plugins/service.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:path/path.dart' as p;

import 'android_bridge.dart';
import 'backend.dart';
import 'config.dart';
import 'desktop_runner.dart';
import 'engine.dart';
import 'singbox_core_api.dart';

/// The backend the app runs while sing-box is selected.
final singBoxBackend = _platformBackend();

SingBoxBackend _platformBackend() {
  final android = service;
  if (android != null) singBoxCoreApi.tailnet = const SingBoxAndroidBridge();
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

Future<SingBoxDesktopRunner> _desktopRunner() async => SingBoxDesktopRunner(
  executable: appPath.singBoxPath,
  workingDirectory: await appPath.singBoxDirPath,
  onLog: (line) => commonPrint.log('sing-box: $line'),
);

/// A fresh Clash API port and secret for each app run, the cache file in the
/// sing-box directory and, on Android, the TUN the VPN service opens.
Future<SingBoxInjection> _injection() async {
  final directory = await appPath.singBoxDirPath;
  await Directory(directory).create(recursive: true);
  return SingBoxInjection(
    clashApiPort: await pickLoopbackPort(),
    clashApiSecret: newClashApiSecret(),
    cacheFilePath: p.join(directory, 'cache.db'),
    platformTun: system.isAndroid,
    findProcess: globalState.container
        .read(appSettingProvider)
        .trafficStatistics,
  );
}

/// The VPN service reads its options from the shared state.
Future<void> _syncAndroidState(Service android) async {
  await globalState.container.read(vpnOptionsProvider.future);
  final error = await android.syncState(
    globalState.container.read(sharedStateProvider),
  );
  if (error.isNotEmpty) throw StateError(error);
}
