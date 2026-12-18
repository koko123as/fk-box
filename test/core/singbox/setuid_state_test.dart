import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/core/singbox/setuid_state.dart';

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('mewbox_setuid_state_');
  });

  tearDown(() => directory.deleteSync(recursive: true));

  SetuidCommandRunner runner({int uid = 501, int owner = 0}) {
    return (executable, arguments) async => switch (executable) {
      'id' => ProcessResult(
        1,
        0,
        arguments.single == '-u' ? '$uid\n' : '20\n',
        '',
      ),
      _ => ProcessResult(1, 0, '$owner\n', ''),
    };
  }

  test('only a tailscale endpoint without a state directory moves', () {
    const config =
        '{"endpoints":[{"type":"tailscale","tag":"a"},'
        '{"type":"tailscale","tag":"b","state_directory":""},'
        '{"type":"tailscale","tag":"c","state_directory":"x"},'
        '{"type":"wireguard","tag":"d"}]}';

    final endpoints =
        (jsonDecode(withSetuidState(config)) as Map)['endpoints'] as List;

    expect(endpoints.map((endpoint) => endpoint['state_directory']), [
      'tailscale-elevated',
      'tailscale-elevated',
      'x',
      null,
    ]);
  });

  test('a config without tailscale is written as it came', () {
    expect(withSetuidState('{"endpoints":[]}'), '{"endpoints":[]}');
    expect(withSetuidState('{}'), '{}');
    expect(withSetuidState('not json'), 'not json');
  });

  test('the sudo variables name the user, never root', () async {
    expect(await setuidOwnerEnvironment(runner()), {
      'SUDO_UID': '501',
      'SUDO_GID': '20',
    });
    expect(await setuidOwnerEnvironment(runner(uid: 0)), isNull);
  });

  test('state another user owns is renamed, the user\'s own kept', () async {
    File('${directory.path}/cache.db').writeAsStringSync('');
    Directory('${directory.path}/tailscale').createSync();

    final moved = await setAsideForeignState(
      directory.path,
      runner(),
      isMacOS: true,
      now: () => DateTime.fromMillisecondsSinceEpoch(7),
    );

    expect(moved, [
      '${directory.path}/cache.db.root-7',
      '${directory.path}/tailscale.root-7',
    ]);
    expect(
      Directory('${directory.path}/tailscale.root-7').existsSync(),
      isTrue,
    );

    File('${directory.path}/cache.db').writeAsStringSync('');
    expect(
      await setAsideForeignState(
        directory.path,
        runner(owner: 501),
        isMacOS: false,
      ),
      isEmpty,
    );
    expect(File('${directory.path}/cache.db').existsSync(), isTrue);
  });

  test('nothing is moved when the owner cannot be read', () async {
    File('${directory.path}/cache.db').writeAsStringSync('');

    final moved = await setAsideForeignState(
      directory.path,
      (executable, arguments) async => ProcessResult(1, 1, '', 'no'),
      isMacOS: false,
    );

    expect(moved, isEmpty);
    expect(File('${directory.path}/cache.db').existsSync(), isTrue);
  });
}
