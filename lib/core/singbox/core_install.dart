import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:mew_box/common/exception.dart';
import 'package:path/path.dart' as p;

import 'desktop_runner.dart' show SingBoxProcessRunner;

const singBoxVersion = '1.14.9';

/// `tool/singbox/sing-box-1.14.9.sha256`, which the build checks too.
const singBoxReleaseSha256 = {
  'sing-box-1.14.9-darwin-amd64.tar.gz':
      'fd04b6a862e146e63d0669d2f94d390e128023a6a0290f25a16f243457d1a4c6',
  'sing-box-1.14.9-darwin-arm64.tar.gz':
      'eabde74438348b7e4566515eb76a7b575578fd38578189ecbd98586e50c462b5',
  'sing-box-1.14.9-linux-amd64.tar.gz':
      '24cadd90f6907ea0c5786a7dd61a3bfc1aa6b6fd0c4455fcf8737b57f6018f33',
  'sing-box-1.14.9-linux-arm64.tar.gz':
      '4b5430e10694163a03abe0781213a4e1d9120394c21b65edcd6337d1b3a0d505',
  'sing-box-1.14.9-windows-amd64.zip':
      '51fe912f6b357aca1863a747e9e521603c922fdc1557eecbef5f1271186c76f1',
  'sing-box-1.14.9-windows-arm64.zip':
      '6b7e7f617d02b80d62ea6c8feac940cfa476fd6c3006d75365caa38014a07d2d',
};

typedef SingBoxDownload = Future<void> Function(String url, String path);

String? singBoxAssetName(Abi abi, {String version = singBoxVersion}) {
  final target = switch (abi) {
    Abi.linuxX64 => ('linux', 'amd64', 'tar.gz'),
    Abi.linuxArm64 => ('linux', 'arm64', 'tar.gz'),
    Abi.macosX64 => ('darwin', 'amd64', 'tar.gz'),
    Abi.macosArm64 => ('darwin', 'arm64', 'tar.gz'),
    Abi.windowsX64 => ('windows', 'amd64', 'zip'),
    Abi.windowsArm64 => ('windows', 'arm64', 'zip'),
    _ => null,
  };
  if (target == null) return null;
  final (os, arch, extension) = target;
  return 'sing-box-$version-$os-$arch.$extension';
}

String singBoxAssetUrl(String name, {String version = singBoxVersion}) =>
    'https://github.com/SagerNet/sing-box/releases/download/v$version/$name';

String? parseSingBoxVersion(String output) =>
    RegExp(r'sing-box version (\S+)').firstMatch(output)?.group(1);

/// Installs the official release of [version] at [executable] when it is
/// missing or reports another version.
final class SingBoxCoreInstaller {
  final String executable;
  final String version;
  final Abi abi;
  final SingBoxProcessRunner _run;
  final SingBoxDownload _download;

  SingBoxCoreInstaller({
    required this.executable,
    this.version = singBoxVersion,
    Abi? abi,
    SingBoxProcessRunner? run,
    SingBoxDownload? download,
  }) : abi = abi ?? Abi.current(),
       _run = run ?? Process.run,
       _download = download ?? _dioDownload;

  Future<String?> installedVersion() async {
    if (!await File(executable).exists()) return null;
    try {
      final result = await _run(executable, ['version']);
      if (result.exitCode != 0) return null;
      return parseSingBoxVersion('${result.stdout}');
    } on ProcessException {
      return null;
    }
  }

  Future<bool> ensure() async {
    if (await installedVersion() == version) return false;
    await install();
    return true;
  }

  Future<void> install() async {
    final name =
        singBoxAssetName(abi, version: version) ??
        (throw const SingBoxException(SingBoxError.noRelease));
    final work = await Directory.systemTemp.createTemp('mewbox-sing-box-');
    try {
      final archive = p.join(work.path, name);
      await _download(singBoxAssetUrl(name, version: version), archive);
      final bytes = await File(archive).readAsBytes();
      final expected = singBoxReleaseSha256[name];
      if (expected != null && sha256.convert(bytes).toString() != expected) {
        throw const SingBoxException(SingBoxError.checksumMismatch);
      }
      final files = await Isolate.run(() => unpackSingBoxRelease(name, bytes));
      await _place(files);
    } finally {
      await work.delete(recursive: true);
    }
    final installed = await installedVersion();
    if (installed != version) {
      throw SingBoxException(SingBoxError.wrongVersion, installed, version);
    }
  }

  /// A failed write leaves the binary that was there.
  Future<void> _place(Map<String, Uint8List> files) async {
    final directory = p.dirname(executable);
    await Directory(directory).create(recursive: true);
    for (final MapEntry(key: name, value: bytes) in files.entries) {
      final target = name.startsWith('sing-box')
          ? executable
          : p.join(directory, name);
      final staged = File('$target.download');
      await staged.writeAsBytes(bytes, flush: true);
      if (!Platform.isWindows) {
        await _run('chmod', ['755', staged.path]);
      }
      await staged.rename(target);
    }
  }
}

Map<String, Uint8List> unpackSingBoxRelease(String name, List<int> bytes) {
  final archive = name.endsWith('.zip')
      ? ZipDecoder().decodeBytes(bytes)
      : TarDecoder().decodeBytes(const GZipDecoder().decodeBytes(bytes));
  final files = <String, Uint8List>{};
  for (final file in archive.files) {
    final base = p.posix.basename(file.name);
    if (!file.isFile || base == 'LICENSE' || base.isEmpty) continue;
    final content = file.readBytes();
    if (content != null) files[base] = content;
  }
  if (!files.keys.any((name) => name.startsWith('sing-box'))) {
    throw const SingBoxException(SingBoxError.noBinary);
  }
  return files;
}

Future<void> _dioDownload(String url, String path) async {
  final dio = Dio();
  try {
    await dio.download(url, path);
  } on DioException catch (error) {
    throw SingBoxException(
      SingBoxError.downloadFailed,
      error.message ?? error.type.name,
    );
  } finally {
    dio.close();
  }
}
