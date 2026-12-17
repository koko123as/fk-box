import 'dart:convert';
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:setup_hooks/src/artifact_set.dart';
import 'package:setup_hooks/src/build.dart';
import 'package:setup_hooks/src/helper_builder.dart';
import 'package:setup_hooks/src/singbox.dart';
import 'package:setup_hooks/src/target.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('setup_helper_');
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('builds the Windows Helper as a service and the Linux one without', () {
    const windows = Target(OS.windows, Architecture.x64);
    const linux = Target(OS.linux, Architecture.arm64);

    expect(helperCargoArguments(windows), [
      'build',
      '--locked',
      '--target',
      'x86_64-pc-windows-msvc',
      '--features',
      'windows-service',
      '--release',
    ]);
    expect(helperCargoArguments(linux), [
      'build',
      '--locked',
      '--target',
      'aarch64-unknown-linux-gnu',
      '--release',
    ]);
  });

  test('pins the Helper to the sing-box it starts', () {
    const windows = Target(OS.windows, Architecture.x64);
    const linux = Target(OS.linux, Architecture.x64);

    expect(
      helperEnvironment(windows, coreSha256: 'abc', library: 'libcronet.dll'),
      {
        'CORE_SHA256': 'abc',
        'CORE_NAME': 'sing-box.exe',
        'CORE_LIBRARY': 'libcronet.dll',
      },
    );
    expect(
      helperEnvironment(linux, coreSha256: 'abc', library: '')['CORE_NAME'],
      'sing-box',
    );
  });

  test('names the library sing-box loads, if the release has one', () {
    expect(helperLibraryOf(['sing-box.exe', 'libcronet.dll']), 'libcronet.dll');
    expect(helperLibraryOf(['sing-box']), '');
  });

  test('only Windows and Linux bundle a Helper', () {
    expect(const Target(OS.windows, Architecture.x64).hasHelper, isTrue);
    expect(const Target(OS.linux, Architecture.x64).hasHelper, isTrue);
    expect(const Target(OS.macOS, Architecture.arm64).hasHelper, isFalse);
  });

  test(
    'publishes the Helper beside sing-box with its hash in the manifest',
    () async {
      const target = Target(OS.linux, Architecture.x64);
      final stage = Directory(singBoxStage(root.path, target))
        ..createSync(recursive: true);
      final core = File(p.join(stage.path, 'sing-box'))
        ..writeAsStringSync('sing-box binary');
      final helper = File(p.join(root.path, 'built', 'helper'))
        ..createSync(recursive: true)
        ..writeAsStringSync('helper binary');
      String? pinned;

      final report = await buildPlatform(
        BuildRequest(rootDir: root.path, target: target),
        buildHelper: (target, {required coreSha256, required library}) async {
          pinned = coreSha256;
          return (path: helper.path, inputs: [helper.path]);
        },
      );

      final expected = sha256.convert(core.readAsBytesSync()).toString();
      expect(pinned, expected);
      final manifest =
          jsonDecode(
                File(
                  p.join(report.outputDirectory, manifestName),
                ).readAsStringSync(),
              )
              as Map;
      expect(manifest['coreSha256'], expected);
      expect(manifest['files'], [helperName, manifestName, 'sing-box']);
      expect(
        File(p.join(report.outputDirectory, helperName)).readAsStringSync(),
        'helper binary',
      );
      expect(report.inputs, contains(helper.path));
    },
  );

  test('macOS publishes sing-box alone', () async {
    const target = Target(OS.macOS, Architecture.arm64);
    final stage = Directory(singBoxStage(root.path, target))
      ..createSync(recursive: true);
    File(p.join(stage.path, 'sing-box')).writeAsStringSync('sing-box binary');

    final report = await buildPlatform(
      BuildRequest(rootDir: root.path, target: target),
      buildHelper: (_, {required coreSha256, required library}) =>
          fail('macOS has no Helper'),
    );

    final manifest =
        jsonDecode(
              File(
                p.join(report.outputDirectory, manifestName),
              ).readAsStringSync(),
            )
            as Map;
    expect(manifest.containsKey('coreSha256'), isFalse);
    expect(manifest['files'], ['sing-box']);
  });
}
