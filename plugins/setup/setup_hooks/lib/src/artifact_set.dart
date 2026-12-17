import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import 'error.dart';

final _log = Logger('artifact_set');

const artifactsDir = 'libclash';
const currentName = 'current';
const manifestName = 'manifest.json';
const _partialName = '.partial';

/// No install says when it is done with a set, so a published one is never
/// changed or removed: one that no longer holds its files fails the build.
/// On Windows the rename over [currentName] fails while an installer holds it
/// open (`MoveFileExW`, `MOVEFILE_REPLACE_EXISTING`), and the build is rerun.
Future<String> publishSet(String dir, Map<String, String> files) async {
  final names = files.keys.toList()..sort();
  final manifest = utf8.encode('${jsonEncode({'files': names})}\n');
  final members = {
    for (final name in names)
      name: (
        bytes: File(files[name]!).readAsBytesSync(),
        mode: _mode(files[name]!),
      ),
    manifestName: (bytes: manifest, mode: null),
  };
  final id = sha256
      .convert(
        utf8.encode(
          [
            for (final MapEntry(key: name, value: member) in members.entries)
              '$name ${sha256.convert(member.bytes)} ${member.mode}',
          ].join('\n'),
        ),
      )
      .toString()
      .substring(0, 16);
  final set = Directory(p.join(dir, id));

  if (set.existsSync()) {
    for (final MapEntry(key: name, value: member) in members.entries) {
      if (!_reusable(p.join(set.path, name), member.bytes, member.mode)) {
        throw BuildException(
          '${p.join(set.path, name)} is not what the set was published with; '
          'delete $dir and build again',
        );
      }
    }
  } else {
    final partial = Directory(p.join(dir, _partialName));
    if (partial.existsSync()) partial.deleteSync(recursive: true);
    partial.createSync(recursive: true);
    for (final name in names) {
      File(files[name]!).copySync(p.join(partial.path, name));
    }
    File(p.join(partial.path, manifestName)).writeAsBytesSync(manifest);
    partial.renameSync(set.path);
  }

  final current = File(p.join(dir, currentName));
  if (!current.existsSync() || current.readAsStringSync().trim() != id) {
    File(p.join(dir, '.$currentName'))
      ..writeAsStringSync('$id\n', flush: true)
      ..renameSync(current.path);
    _log.info('Published: ${set.path}');
  }
  return set.path;
}

String? _mode(String path) => Platform.isWindows
    ? null
    : (File(path).statSync().mode & 0x1ff).toRadixString(8);

bool _reusable(String path, List<int> bytes, String? mode) {
  if (FileSystemEntity.typeSync(path, followLinks: false) !=
      FileSystemEntityType.file) {
    return false;
  }
  return (mode == null || _mode(path) == mode) &&
      sha256.convert(File(path).readAsBytesSync()) == sha256.convert(bytes);
}
