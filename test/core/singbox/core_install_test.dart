import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/singbox/core_install.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Matcher _singBox(SingBoxError kind) =>
    isA<SingBoxException>().having((e) => e.kind, 'kind', kind);

void main() {
  test('picks the official release archive for each desktop platform', () {
    expect(
      singBoxAssetName(Abi.windowsX64),
      'sing-box-1.14.9-windows-amd64.zip',
    );
    expect(
      singBoxAssetName(Abi.windowsArm64),
      'sing-box-1.14.9-windows-arm64.zip',
    );
    expect(
      singBoxAssetName(Abi.macosArm64),
      'sing-box-1.14.9-darwin-arm64.tar.gz',
    );
    expect(
      singBoxAssetName(Abi.macosX64),
      'sing-box-1.14.9-darwin-amd64.tar.gz',
    );
    expect(
      singBoxAssetName(Abi.linuxX64, version: '1.15.0'),
      'sing-box-1.15.0-linux-amd64.tar.gz',
    );
    expect(
      singBoxAssetName(Abi.linuxArm64),
      'sing-box-1.14.9-linux-arm64.tar.gz',
    );
    expect(singBoxAssetName(Abi.androidArm64), isNull);
    expect(
      singBoxAssetUrl('sing-box-1.14.9-linux-amd64.tar.gz'),
      'https://github.com/SagerNet/sing-box/releases/download/v1.14.9/'
      'sing-box-1.14.9-linux-amd64.tar.gz',
    );
  });

  test('pins every archive the build checks to the same SHA-256', () {
    final sums = File(
      'tool/singbox/sing-box-$singBoxVersion.sha256',
    ).readAsLinesSync().where((line) => line.trim().isNotEmpty);
    expect({
      for (final line in sums)
        line.split(RegExp(r'\s+'))[1]: line.split(RegExp(r'\s+'))[0],
    }, singBoxReleaseSha256);
  });

  test('reads the version sing-box prints', () {
    expect(
      parseSingBoxVersion(
        'sing-box version 1.14.9\n\nEnvironment: go1.26.11 linux/amd64\n',
      ),
      '1.14.9',
    );
    expect(
      parseSingBoxVersion('sing-box version 1.15.0-beta.2'),
      '1.15.0-beta.2',
    );
    expect(parseSingBoxVersion('command not found'), isNull);
  });

  group('installer', () {
    late Directory root;
    late String executable;
    late List<String> downloads;

    setUp(() {
      root = Directory.systemTemp.createTempSync('mewbox_core_install_');
      executable = p.join(root.path, 'app', 'sing-box');
      downloads = [];
    });

    tearDown(() => root.deleteSync(recursive: true));

    /// A sing-box that prints the version written into it.
    Future<ProcessResult> run(String command, List<String> arguments) async {
      if (command != executable) return ProcessResult(0, 0, '', '');
      final file = File(executable);
      if (!file.existsSync()) throw const ProcessException('sing-box', []);
      return ProcessResult(
        0,
        0,
        'sing-box version ${file.readAsStringSync()}\n',
        '',
      );
    }

    SingBoxCoreInstaller installer(String version, List<int> archive) {
      return SingBoxCoreInstaller(
        executable: executable,
        version: version,
        abi: Abi.linuxX64,
        run: run,
        download: (url, path) async {
          downloads.add(url);
          await File(path).writeAsBytes(archive);
        },
      );
    }

    List<int> release(String version, String printed) {
      final folder = 'sing-box-$version-linux-amd64';
      final archive = Archive()
        ..addFile(ArchiveFile.string('$folder/sing-box', printed))
        ..addFile(ArchiveFile.string('$folder/LICENSE', 'GPL'))
        ..addFile(ArchiveFile.string('$folder/libcronet.so', 'lib'));
      return const GZipEncoder().encodeBytes(TarEncoder().encodeBytes(archive));
    }

    test('leaves a sing-box of the version alone', () async {
      File(executable)
        ..createSync(recursive: true)
        ..writeAsStringSync('9.9.9');

      expect(await installer('9.9.9', const []).ensure(), isFalse);
      expect(downloads, isEmpty);
    });

    test('installs a missing sing-box from its release', () async {
      final subject = installer('9.9.9', release('9.9.9', '9.9.9'));

      expect(await subject.installedVersion(), isNull);
      expect(await subject.ensure(), isTrue);

      const release = 'https://github.com/SagerNet/sing-box/releases/download';
      expect(downloads, [
        '$release/v9.9.9/sing-box-9.9.9-linux-amd64.tar.gz',
      ]);
      expect(await subject.installedVersion(), '9.9.9');
      final directory = p.dirname(executable);
      expect(File(p.join(directory, 'libcronet.so')).readAsStringSync(), 'lib');
      expect(File(p.join(directory, 'LICENSE')).existsSync(), isFalse);
    });

    test('replaces a sing-box of another version', () async {
      File(executable)
        ..createSync(recursive: true)
        ..writeAsStringSync('1.0.0');

      expect(
        await installer('9.9.9', release('9.9.9', '9.9.9')).ensure(),
        isTrue,
      );
      expect(File(executable).readAsStringSync(), '9.9.9');
    });

    test('refuses a pinned release whose SHA-256 differs', () async {
      final archive = release(singBoxVersion, singBoxVersion);
      expect(
        sha256.convert(archive).toString(),
        isNot(singBoxReleaseSha256['sing-box-1.14.9-linux-amd64.tar.gz']),
      );

      await expectLater(
        installer(singBoxVersion, archive).install(),
        throwsA(_singBox(SingBoxError.checksumMismatch)),
      );
      expect(File(executable).existsSync(), isFalse);
    });

    test('fails when the unpacked sing-box reports another version', () async {
      await expectLater(
        installer('9.9.9', release('9.9.9', '1.0.0')).install(),
        throwsA(_singBox(SingBoxError.wrongVersion)),
      );
    });
  });

  test('unpacks the binary of a Windows release', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.string('sing-box-1.14.9-windows-amd64/sing-box.exe', 'x'),
      );
    final files = unpackSingBoxRelease(
      'sing-box-1.14.9-windows-amd64.zip',
      ZipEncoder().encodeBytes(archive),
    );

    expect(files.keys, ['sing-box.exe']);
    expect(utf8.decode(files['sing-box.exe']!), 'x');
  });

  test('a release without sing-box is refused', () {
    final archive = Archive()..addFile(ArchiveFile.string('x/README', 'r'));

    expect(
      () => unpackSingBoxRelease('x.zip', ZipEncoder().encodeBytes(archive)),
      throwsA(_singBox(SingBoxError.noBinary)),
    );
  });
}
