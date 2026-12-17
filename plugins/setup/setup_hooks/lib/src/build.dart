import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import 'artifact_set.dart';
import 'build_cache.dart';
import 'error.dart';
import 'fingerprint.dart';
import 'helper_builder.dart';
import 'singbox.dart';
import 'target.dart';

final _log = Logger('setup_hooks');

class BuildRequest {
  const BuildRequest({
    required this.rootDir,
    required this.target,
    this.harnessDir,
  });

  final String rootDir;
  final Target target;

  final String? harnessDir;
}

class BuildReport {
  const BuildReport({
    required this.inputs,
    required this.inputDirectories,
    required this.outputDirectory,
    required this.current,
  });

  final List<String> inputs;

  /// Directories whose listing the build read, so a file added there reruns
  /// the hook.
  final List<String> inputDirectories;

  /// The published set; a directory dependency hashes child names, so a
  /// member removed from it reruns the hook.
  final String outputDirectory;

  /// The pointer installers read to choose the set.
  final String current;
}

Future<BuildReport> buildPlatform(
  BuildRequest request, {
  HelperBuild? buildHelper,
}) async {
  final stopwatch = Stopwatch()..start();
  final target = request.target;
  final rootDir = request.rootDir;
  final cache = BuildCache(rootDir: rootDir);
  final harnessInputs = switch (request.harnessDir) {
    null => const <String>[],
    final dir => collectPackageInputs(dir),
  };

  return cache.locked(target.key, () async {
    final files = singBoxFiles(rootDir, target);
    final stage = singBoxStage(rootDir, target);
    if (files.isEmpty) {
      throw BuildException(
        'No sing-box release is staged in $stage; run '
        '`bash tool/singbox/fetch.sh <linux|windows|macos> <x64|arm64>` first',
      );
    }
    final inputs = {...files.values, ...harnessInputs};
    final core = files['$singBoxName${target.executableExtension}'];
    String? coreSha256;
    if (target.hasHelper && core != null) {
      coreSha256 = sha256.convert(File(core).readAsBytesSync()).toString();
      final helper =
          await (buildHelper ??
              HelperBuilder(
                rootDir: rootDir,
                cache: cache,
                harnessInputs: harnessInputs,
              ).build)(
            target,
            coreSha256: coreSha256,
            library: helperLibraryOf(files.keys),
          );
      files['$helperName${target.executableExtension}'] = helper.path;
      inputs.addAll(helper.inputs);
    }
    final set = await publishSet(
      p.join(rootDir, artifactsDir, target.key),
      files,
      coreSha256: coreSha256,
    );
    _log.info('Done in ${stopwatch.elapsed}: $set');
    return BuildReport(
      inputs: inputs.toList()..sort(),
      inputDirectories: [stage],
      outputDirectory: set,
      current: p.join(p.dirname(set), currentName),
    );
  });
}
