import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/profile_import.dart';
import 'package:path/path.dart' show join;

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('profile_import_test');
  });

  tearDown(() => dir.delete(recursive: true));

  Future<String> write(String name, List<int> bytes) async {
    final file = File(join(dir.path, name));
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<Map<Object?, Object?>?> refuse(String path) {
    fail('a JSON document is never handed to libbox');
  }

  test('a JSON document is a local profile named for its file', () async {
    final config = utf8.encode('  \n{"outbounds": []}');
    final path = await write('home.json', config);

    final profile = await readImportedProfile(path, decode: refuse);

    expect(profile, isA<ImportedLocalProfile>());
    profile as ImportedLocalProfile;
    expect(profile.label, 'home');
    expect(profile.content, config);
  });

  test('a JSON document behind a byte order mark stays a config', () async {
    final path = await write('bom.json', [
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode('{}'),
    ]);

    final profile = await readImportedProfile(path, decode: refuse);

    expect(profile, isA<ImportedLocalProfile>());
  });

  test('a remote .bpf profile is added by its url and name', () async {
    final path = await write('work.bpf', [0x03, 0x01]);

    final profile = await readImportedProfile(
      path,
      decode: (_) async => {
        'name': 'Work',
        'type': 'remote',
        'url': 'https://example.com/sub',
      },
    );

    expect(profile, isA<ImportedRemoteProfile>());
    profile as ImportedRemoteProfile;
    expect(profile.label, 'Work');
    expect(profile.url, 'https://example.com/sub');
  });

  test('a local .bpf profile carries its config', () async {
    final path = await write('local.bpf', [0x03, 0x01]);

    final profile = await readImportedProfile(
      path,
      decode: (_) async => {'name': '', 'type': 'local', 'config': '{}'},
    );

    expect(profile, isA<ImportedLocalProfile>());
    profile as ImportedLocalProfile;
    expect(profile.label, 'local');
    expect(utf8.decode(profile.content), '{}');
  });

  test('a file libbox cannot read, or of another type, is refused', () async {
    final path = await write('other.bin', [0x00]);

    await expectLater(
      readImportedProfile(path, decode: (_) async => null),
      throwsFormatException,
    );
    await expectLater(
      readImportedProfile(path, decode: (_) async => {'type': 'icloud'}),
      throwsFormatException,
    );
    await expectLater(
      readImportedProfile(
        path,
        decode: (_) async => {'type': 'remote', 'url': 'file:///etc'},
      ),
      throwsFormatException,
    );
  });
}
