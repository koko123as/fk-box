import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/singbox/elevated_policy.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory directory;
  late String run;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('mewbox_policy_');
    run = p.join(directory.path, 'sing-box');
    Directory(run).createSync();
  });

  tearDown(() => directory.deleteSync(recursive: true));

  SingBoxException? check(Map<String, Object?> config) =>
      elevatedConfigViolation(config, run, environment: const {});

  Matcher refused(SingBoxError kind, String subject) => isA<SingBoxException>()
      .having((error) => error.kind, 'kind', kind)
      .having((error) => error.detail, 'detail', subject);

  String outside(String name) => p.join(directory.path, name);

  test('the app config runs', () {
    expect(
      check({
        'experimental': {
          'cache_file': {'enabled': true, 'path': p.join(run, 'cache.db')},
        },
        'outbounds': [
          {
            'type': 'vless',
            'transport': {'type': 'ws', 'path': '/ws'},
          },
        ],
        'endpoints': [
          {'type': 'tailscale', 'tag': 'ts'},
        ],
        'route': {
          'rule_set': [
            {'type': 'local', 'path': 'rule-sets/a.srs'},
          ],
        },
        'dns': {
          'servers': [
            {'type': 'https', 'path': '/dns-query'},
          ],
        },
        'log': {'output': 'stderr'},
      }),
      isNull,
    );
  });

  test('each insecure feature is refused', () {
    expect(
      check({
        'ntp': {'enabled': true, 'write_to_system': true},
      }),
      refused(SingBoxError.insecureFeature, 'NTP `write_to_system`'),
    );
    expect(
      check({
        'ntp': {'enabled': false, 'write_to_system': true},
      }),
      isNull,
    );
    expect(
      check({
        'outbounds': [
          {'type': 'tor'},
        ],
      }),
      refused(SingBoxError.insecureFeature, 'Tor outbound'),
    );
    expect(
      check({
        'endpoints': [
          {
            'type': 'tailscale',
            'ssh_server': {'enabled': true},
          },
        ],
      }),
      refused(SingBoxError.insecureFeature, 'Tailscale `ssh_server`'),
    );
    for (final name in ['csd', 'hip', 'tncc']) {
      expect(
        check({
          'endpoints': [
            {
              'type': 'openconnect',
              name: {'wrapper_path': '/bin/sh'},
            },
          ],
        }),
        refused(
          SingBoxError.insecureFeature,
          'OpenConnect `$name.wrapper_path`',
        ),
      );
    }
  });

  test('every path key stays in the working directory', () {
    for (final key in elevatedPathKeys) {
      expect(
        check({
          'outbounds': [
            {
              'tls': {key: outside('x')},
            },
          ],
        }),
        refused(SingBoxError.externalPath, outside('x')),
        reason: key,
      );
      expect(
        check({
          'certificate': {
            key: [p.join(run, 'x')],
          },
        }),
        isNull,
        reason: key,
      );
    }
  });

  test('placed paths stay in the working directory', () {
    final out = outside('x');
    final configs = <Map<String, Object?>>[
      {
        'log': {'output': out},
      },
      {
        'experimental': {
          'cache_file': {'path': out},
        },
      },
      {
        'route': {
          'rule_set': [
            {'type': 'local', 'path': out},
          ],
        },
      },
      {
        'route': {
          'geoip': {'path': out},
        },
      },
      {
        'route': {
          'geosite': {'path': out},
        },
      },
      {
        'dns': {
          'servers': [
            {
              'type': 'hosts',
              'path': ['hosts', out],
            },
          ],
        },
      },
      {
        'services': [
          {
            'type': 'api',
            'dashboard': {'path': out},
          },
        ],
      },
      {
        'inbounds': [
          {
            'type': 'hysteria2',
            'masquerade': {'type': 'file', 'directory': out},
          },
        ],
      },
      {
        'inbounds': [
          {'type': 'hysteria2', 'masquerade': 'file://$out'},
        ],
      },
    ];
    for (final config in configs) {
      expect(
        check(config),
        refused(SingBoxError.externalPath, out),
        reason: '$config',
      );
    }
  });

  test('a relative path may not climb out', () {
    expect(
      check({
        'log': {'output': '../box.log'},
      }),
      refused(SingBoxError.externalPath, '../box.log'),
    );
    expect(
      check({
        'log': {'output': 'logs/../box.log'},
      }),
      isNull,
    );
  });

  test('an environment variable is checked as it expands', () {
    expect(
      elevatedConfigViolation(
        {
          'endpoints': [
            {'type': 'tailscale', 'state_directory': r'$OUT/ts'},
          ],
        },
        run,
        environment: {'OUT': directory.path},
      ),
      refused(SingBoxError.externalPath, r'$OUT/ts'),
    );
    expect(expandEnvironment(r'${A}/$B/c', {'A': 'x'}), 'x//c');
  });

  test('a symlink out of the working directory is followed', () {
    Directory(outside('etc')).createSync();
    Link(p.join(run, 'etc')).createSync(outside('etc'));

    expect(
      check({
        'log': {'output': 'etc/new.log'},
      }),
      refused(SingBoxError.externalPath, 'etc/new.log'),
    );
  }, skip: Platform.isWindows);
}
