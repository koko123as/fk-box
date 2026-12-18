import 'dart:io';

const _replaceAttempts = 10;
const _replaceRetryDelay = Duration(milliseconds: 50);

extension FileExt on File {
  Future<void> safeCopy(String newPath) async {
    if (!await exists()) {
      return;
    }
    final targetFile = File(newPath);
    if (!await targetFile.exists()) {
      await targetFile.create(recursive: true);
    }
    await copy(newPath);
  }

  Future<File> safeWriteAsString(String str) async {
    if (!await exists()) {
      await create(recursive: true);
    }
    return writeAsString(str);
  }

  Future<File> safeWriteAsBytes(List<int> bytes) async {
    if (!await exists()) {
      await create(recursive: true);
    }
    return writeAsBytes(bytes);
  }

  /// Writes to one file must not overlap: they share the temporary sibling.
  Future<void> writeAsStringAtomically(
    String content, {
    bool private = false,
  }) => _replaceAtomically(
    (temp) => temp.writeAsString(content, flush: true),
    private: private,
  );

  Future<void> writeAsBytesAtomically(List<int> bytes) =>
      _replaceAtomically((temp) => temp.writeAsBytes(bytes, flush: true));

  Future<void> _replaceAtomically(
    Future<void> Function(File temp) write, {
    bool private = false,
  }) async {
    final temp = File('$path.$pid.tmp');
    try {
      await temp.parent.create(recursive: true);
      if (private && !Platform.isWindows) await temp._makePrivate();
      await write(temp);
      await temp._renameRetryingWhileHeldOpen(path);
    } catch (_) {
      await temp.delete().then((_) {}, onError: (_) {});
      rethrow;
    }
  }

  Future<void> _makePrivate() async {
    await writeAsString('');
    final result = await Process.run('chmod', ['600', path]);
    if (result.exitCode != 0) {
      throw FileSystemException('chmod 600 failed: ${result.stderr}', path);
    }
  }

  Future<void> _renameRetryingWhileHeldOpen(String target) async {
    for (var attempt = 1; ; attempt++) {
      try {
        await rename(target);
        return;
      } on FileSystemException {
        if (attempt == _replaceAttempts) rethrow;
        await Future<void>.delayed(_replaceRetryDelay);
      }
    }
  }
}

extension FileSystemEntityExt on FileSystemEntity {
  Future<void> safeDelete({bool recursive = false}) async {
    if (!await exists()) {
      return;
    }
    await delete(recursive: recursive);
  }
}

Future<void> safeDeletePath(String path) async {
  final entity = switch (FileSystemEntity.typeSync(path)) {
    FileSystemEntityType.directory => Directory(path),
    _ => File(path),
  };
  await entity.safeDelete(recursive: true);
}
