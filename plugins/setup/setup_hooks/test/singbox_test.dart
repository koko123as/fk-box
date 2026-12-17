import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:path/path.dart' as p;
import 'package:setup_hooks/src/build.dart';
import 'package:setup_hooks/src/error.dart';
import 'package:setup_hooks/src/singbox.dart';
import 'package:setup_hooks/src/target.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('setup_singbox_');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  test('stages nothing when the release was not fetched', () {
    const target = Target(OS.linux, Architecture.x64);
    expect(singBoxFiles(root.path, target), isEmpty);
  });

  test('publishes every staged file of the target by name', () {
    const target = Target(OS.windows, Architecture.x64);
    final stage = Directory(singBoxStage(root.path, target))
      ..createSync(recursive: true);
    for (final name in ['sing-box.exe', 'libcronet.dll']) {
      File(p.join(stage.path, name)).writeAsStringSync(name);
    }
    Directory(p.join(stage.path, 'nested')).createSync();

    expect(singBoxFiles(root.path, target), {
      'libcronet.dll': p.join(stage.path, 'libcronet.dll'),
      'sing-box.exe': p.join(stage.path, 'sing-box.exe'),
    });
  });

  test('a build with nothing staged names the fetch script', () {
    const target = Target(OS.linux, Architecture.x64);

    expect(
      buildPlatform(BuildRequest(rootDir: root.path, target: target)),
      throwsA(
        isA<BuildException>().having(
          (error) => error.message,
          'message',
          contains('tool/singbox/fetch.sh'),
        ),
      ),
    );
  });
}
