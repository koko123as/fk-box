import 'dart:io';

import 'package:path/path.dart' as p;

import 'target.dart';

/// Where `tool/singbox/fetch.sh` stages the official sing-box release.
const singBoxDir = '.singbox';

String singBoxStage(String rootDir, Target target) =>
    p.join(rootDir, singBoxDir, target.key);

Map<String, String> singBoxFiles(String rootDir, Target target) {
  final dir = Directory(singBoxStage(rootDir, target));
  if (!dir.existsSync()) return const {};
  final files = dir.listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return {for (final file in files) p.basename(file.path): file.path};
}
