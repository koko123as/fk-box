import 'dart:async';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/core/singbox/clash_mapping.dart';
import 'package:mew_box/core/singbox/platform.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/plugins/service.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

/// The lifecycle of the Core and its [api], with the few operations that
/// compose several calls or turn app models into API arguments.
extension type CoreController._(CoreBackend _backend) implements CoreBackend {
  static CoreController? _instance;

  factory CoreController() {
    return _instance ??= CoreController._(singBoxBackend);
  }

  @visibleForTesting
  CoreController.scoped(this._backend);

  static Future<void> ensureHomeDir() async {
    final homePath = await appPath.homeDirPath;
    final homeDir = Directory(homePath);
    final isExists = await homeDir.exists();
    if (!isExists) {
      await homeDir.create(recursive: true);
    }
    await system.grantHomeDirAccess(homePath);
  }

  Service? get androidService => _backend.androidService;

  Future<void> init(int version) async {
    await ensureHomeDir();
    await api.init(home: await appPath.homeDirPath, sdkInt: version);
  }

  Future<String?> _firstIssue(String path) async {
    final issues = await api.validateConfig(path);
    return issues.firstOrNull?.message;
  }

  Future<String?> validateConfig(String path) => _firstIssue(path);

  Future<String?> validateConfigWithData(List<int> data) async {
    final path = await appPath.coreTempFilePath;
    final file = File(path);
    try {
      await file.safeWriteAsBytes(data);
      return await _firstIssue(path);
    } finally {
      await file.safeDelete();
    }
  }

  Future<List<ConfigWarning>> getConfigWarnings() async {
    final warnings = await api.lastWarnings();
    return warnings.map(warningOf).toList();
  }

  Future<void> setupConfig({
    required SetupParams params,
    Future<void> Function()? preloadInvoke,
    void Function()? onApplied,
    int? generation,
  }) async {
    final base = params.base;
    final apply = api.applyConfig(
      profilePath: base?.path,
      overlay: base?.overlay,
      selection: params.selectedMap,
      options: coreOptionsArgOf(params.options),
      host: params.host,
      generation: generation,
    );
    if (preloadInvoke == null) {
      await apply;
      onApplied?.call();
      return;
    }
    try {
      await (apply, preloadInvoke()).wait;
      onApplied?.call();
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      final applyError = error.errors.$1;
      final preloadError = error.errors.$2;
      if (applyError == null) {
        onApplied?.call();
      } else if (preloadError != null) {
        commonPrint.log(
          'preload failed alongside config apply: ${compactError(preloadError.error)}',
          logLevel: coreFailureLogLevel(preloadError.error),
        );
      }
      final failure = applyError ?? preloadError!;
      Error.throwWithStackTrace(failure.error, failure.stackTrace);
    }
  }

  Future<int> updateConfig(ConfigPatch patch, {int? generation}) =>
      api.patchConfig(patch, generation: generation);

  /// The outbounds and endpoints of the profile's JSON by tag and type, its
  /// selector and urltest outbounds as groups.
  Future<Map<String, dynamic>> getProfileOutbounds(int id) async {
    final source = await readTextFileTask(
      await appPath.getProfilePath(id.toString()),
    );
    final outbounds = outboundsOf(decodeSingBoxConfig(source ?? ''));
    List<Map<String, String>> refs(bool groups) => [
      for (final MapEntry(key: name, value: outbound) in outbounds.entries)
        if (outbound['type'] case final String type
            when singBoxGroupTypes.contains(type) == groups)
          {'name': name, 'type': type},
    ];
    return {'proxies': refs(false), 'proxy-groups': refs(true)};
  }
}

final coreController = CoreController();
