import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import 'build_cache.dart';
import 'fingerprint.dart';
import 'path_remap.dart';
import 'target.dart';
import 'util.dart';

final _log = Logger('helper_builder');

const helperDir = 'services/helper';
const helperName = 'MewBoxHelperService';
const singBoxName = 'sing-box';

/// The Helper is pinned to the hash of the sing-box it may start, and told
/// the name of the library sing-box loads beside it, if any.
typedef HelperBuild =
    Future<({String path, List<String> inputs})> Function(
      Target target, {
      required String coreSha256,
      required String library,
    });

List<String> helperCargoArguments(Target target) => [
  'build',
  '--locked',
  '--target',
  target.triple,
  if (target.os == OS.windows) ...['--features', 'windows-service'],
  '--release',
];

Map<String, String> helperEnvironment(
  Target target, {
  required String coreSha256,
  required String library,
}) => {
  'CORE_SHA256': coreSha256,
  'CORE_NAME': '$singBoxName${target.executableExtension}',
  'CORE_LIBRARY': library,
};

class HelperBuilder {
  HelperBuilder({
    required this.rootDir,
    required this.cache,
    this.harnessInputs = const [],
    this.cargo = runCommandStream,
    Map<String, String>? environment,
  }) : _environment = environment ?? Platform.environment;

  final String rootDir;
  final BuildCache cache;
  final List<String> harnessInputs;
  final StreamedCommand cargo;
  final Map<String, String> _environment;

  String get _helperPath => p.join(rootDir, helperDir);

  Future<({String path, List<String> inputs})> build(
    Target target, {
    required String coreSha256,
    required String library,
  }) async {
    final triple = target.triple;
    final args = helperCargoArguments(target);
    final env = {
      ...helperEnvironment(target, coreSha256: coreSha256, library: library),
      ...trimmedPathEnvironment(
        checkoutDir: rootDir,
        toolchainDir: _helperPath,
        targetTriple: triple,
      ),
    };
    final output = p.join(
      cargoTargetDir(_helperPath, _environment),
      triple,
      'release',
      'helper${target.executableExtension}',
    );
    final inputs = await cache.run(
      key: '${target.key}-helper-release',
      fingerprint: () => _fingerprint(target, args, env),
      primaryOutput: output,
      build: () async {
        _log.info('Building the Helper: $target');
        await cargo(
          'cargo',
          args,
          workingDirectory: _helperPath,
          environment: env,
        );
      },
    );
    return (path: output, inputs: inputs);
  }

  Future<Fingerprint> _fingerprint(
    Target target,
    List<String> args,
    Map<String, String> env,
  ) async {
    final builder = FingerprintBuilder(rootDir: rootDir)
      ..addValue('cache_schema', BuildCache.schemaVersion)
      ..addValue('kind', 'helper')
      ..addValue('target', target.triple)
      ..addValue('arguments', args)
      ..addValue('environment', {..._rustEnvironment(), ...env});
    for (final tool in const ['cargo', 'rustc']) {
      final version = runCommand(tool, [
        '--version',
      ], workingDirectory: _helperPath);
      builder.addValue('${tool}_version', (version.stdout as String).trim());
    }
    builder.addFiles(
      collectFiles(
        _helperPath,
        excludedDirectories: const {'target', '.git', '.idea'},
      )..addAll(harnessInputs),
    );
    return builder.finishWithInputs();
  }

  Map<String, String> _rustEnvironment() {
    const exactKeys = {
      'CARGO_BUILD_TARGET',
      'CARGO_ENCODED_RUSTFLAGS',
      'RUSTFLAGS',
      'RUSTUP_TOOLCHAIN',
      'RUSTC_WRAPPER',
      'RUSTC_WORKSPACE_WRAPPER',
    };
    final entries = _environment.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return {
      for (final MapEntry(:key, :value) in entries)
        if (exactKeys.contains(key) ||
            key.startsWith('CARGO_PROFILE_') ||
            key.startsWith('CARGO_TARGET_'))
          key: value,
    };
  }
}

/// The library sing-box loads from its own directory, which the Windows
/// Helper copies with it; none when the release has no library.
String helperLibraryOf(Iterable<String> names) =>
    names.where((name) => name.endsWith('.dll')).firstOrNull ?? '';
