import 'dart:convert';
import 'dart:math';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/javascript.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:flutter_test/flutter_test.dart';

const _injection = SingBoxInjection(clashApiPort: 9090, clashApiSecret: 's');

const _cacheFileFields = {
  'enabled',
  'path',
  'cache_id',
  'store_fakeip',
  'store_rdrc',
  'rdrc_timeout',
  'store_dns',
};

Map<String, Object?> _decode(SingBoxConfig config) {
  return jsonDecode(config.json) as Map<String, Object?>;
}

Matcher _kind(ProfileConfigError kind, [Object? detail]) {
  final matcher = isA<ProfileConfigException>().having(
    (error) => error.kind,
    'kind',
    kind,
  );
  return detail == null
      ? matcher
      : matcher.having((error) => error.detail, 'detail', detail);
}

void main() {
  group('parseSingBoxProfile', () {
    test('accepts a native sing-box JSON object', () {
      final profile = parseSingBoxProfile('{"outbounds": []}');

      expect(profile['outbounds'], isEmpty);
    });

    test('rejects an empty profile', () {
      expect(
        () => parseSingBoxProfile('  '),
        throwsA(_kind(ProfileConfigError.empty)),
      );
    });

    test('rejects a share link', () {
      expect(
        () => parseSingBoxProfile('vless://uuid@example.com:443'),
        throwsA(_kind(ProfileConfigError.shareLink)),
      );
    });

    test('rejects Clash YAML', () {
      expect(
        () => parseSingBoxProfile('proxies:\n  - name: a\n'),
        throwsA(_kind(ProfileConfigError.notJson, isNotEmpty)),
      );
    });

    test('rejects a Clash config written as JSON', () {
      expect(
        () => parseSingBoxProfile('{"proxies": [], "rules": []}'),
        throwsA(_kind(ProfileConfigError.clash)),
      );
    });

    test('rejects a JSON value that is not an object', () {
      expect(
        () => parseSingBoxProfile('[]'),
        throwsA(_kind(ProfileConfigError.notObject)),
      );
    });
  });

  group('mergeSingBoxJson', () {
    test('merges objects deeply and replaces arrays', () {
      final merged = mergeSingBoxJson(
        {
          'log': {'level': 'info', 'timestamp': true},
          'outbounds': [
            {'tag': 'a'},
          ],
        },
        {
          'log': {'level': 'debug'},
          'outbounds': [
            {'tag': 'b'},
          ],
        },
      );

      expect(merged, {
        'log': {'level': 'debug', 'timestamp': true},
        'outbounds': [
          {'tag': 'b'},
        ],
      });
    });

    test('removes a key the override sets to null', () {
      final merged = mergeSingBoxJson({'ntp': 'a', 'log': 'b'}, {'ntp': null});

      expect(merged, {'log': 'b'});
    });

    test('replaces a scalar with an object', () {
      final dns = {'final': 'local'};
      final merged = mergeSingBoxJson({'dns': 'x'}, {'dns': dns});

      expect(merged['dns'], dns);
    });

    test('drops nulls inside an object the base did not have', () {
      final merged = mergeSingBoxJson({}, {
        'a': {'b': null, 'c': 1},
      });

      expect(merged, {
        'a': {'c': 1},
      });
    });
  });

  group('findClashModes', () {
    test('collects modes from route, DNS and logical rules', () {
      final modes = findClashModes({
        'route': {
          'rules': [
            {'clash_mode': 'Global', 'outbound': 'proxy'},
            {
              'type': 'logical',
              'rules': [
                {'clash_mode': 'Direct'},
              ],
            },
            'not a rule',
          ],
        },
        'dns': {
          'rules': [
            {'clash_mode': 'Global'},
            {'clash_mode': ''},
          ],
        },
      });

      expect(modes, ['Rule', 'Global', 'Direct']);
    });

    test('puts the rules\' own modes first and sing-box\'s in its order', () {
      final modes = findClashModes({
        'route': {
          'rules': [
            {'clash_mode': 'Direct'},
            {'clash_mode': 'Rule'},
            {'clash_mode': 'Proxy'},
            {'clash_mode': 'Bypass'},
          ],
        },
      });

      expect(modes, ['Bypass', 'Proxy', 'Rule', 'Direct']);
    });

    test('leads with the default mode the Clash API sets', () {
      final modes = findClashModes({
        'route': {
          'rules': [
            {'clash_mode': 'Global'},
          ],
        },
        'experimental': {
          'clash_api': {'default_mode': 'Proxy'},
        },
      });

      expect(modes, ['Proxy', 'Global']);
    });

    test('is the default mode alone when no rule names one', () {
      expect(findClashModes({'route': 'invalid'}), ['Rule']);
    });
  });

  group('buildSingBoxConfig', () {
    group('on desktop', () {
      SingBoxConfig build(
        String profile, {
        bool tun = false,
        int port = 7890,
        bool allowLan = false,
      }) => buildSingBoxConfig(
        profile: profile,
        injection: SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          cacheFilePath: 'cache.db',
          localInbounds: () => (tun: tun, mixedPort: port, allowLan: allowLan),
        ),
      );

      List<Object?> inbounds(SingBoxConfig config) =>
          _decode(config)['inbounds']! as List<Object?>;

      Object? cachePath(SingBoxConfig config) =>
          ((_decode(config)['experimental']! as Map)['cache_file']!
              as Map)['path'];

      test('adds a loopback mixed inbound for the system proxy when the '
          'profile has none', () {
        final config = build('{}', port: 2080);

        expect(inbounds(config), [
          {
            'type': 'mixed',
            'tag': singBoxMixedTag,
            'listen': '127.0.0.1',
            'listen_port': 2080,
          },
        ]);
        expect(cachePath(config), 'cache.db');
        expect(_decode(config)['route'], isNull);
      });

      test('takes group icons out of what sing-box runs', () {
        final config = build(
          '{"outbounds": ['
          '{"type": "selector", "tag": "Proxy", "icon": "https://x/p.png",'
          ' "outbounds": ["hk"]},'
          '{"type": "urltest", "tag": "auto", "icon": "https://x/a.png",'
          ' "outbounds": ["hk"]},'
          '{"type": "shadowsocks", "tag": "hk", "icon": "https://x/h.png"}'
          ']}',
        );

        expect(config.groupIcons, {
          'Proxy': 'https://x/p.png',
          'auto': 'https://x/a.png',
        });
        expect(config.json, isNot(contains('"icon"')));
        expect(config.withSecret('t').groupIcons, config.groupIcons);
      });

      test('opens the added mixed inbound to the LAN when asked', () {
        expect(inbounds(build('{}', port: 2080, allowLan: true)), [
          {
            'type': 'mixed',
            'tag': singBoxMixedTag,
            'listen': '0.0.0.0',
            'listen_port': 2080,
          },
        ]);
      });

      test('keeps the profile\'s own mixed inbound', () {
        const profile =
            '{"inbounds": [{"type": "mixed", "tag": "m", "listen_port": 1080}]}';

        expect(inbounds(build(profile)), [
          {'type': 'mixed', 'tag': 'm', 'listen_port': 1080},
        ]);
      });

      test('adds an auto-routed TUN while the TUN switch is on', () {
        final config = build('{}', tun: true);

        expect(inbounds(config).first, {
          'type': 'tun',
          'tag': singBoxTunTag,
          'address': ['172.19.0.1/30', 'fdfe:dcba:9876::1/126'],
          'auto_route': true,
          'strict_route': true,
        });
        expect(inbounds(config), hasLength(2));
        expect(_decode(config)['route'], {'auto_detect_interface': true});
        expect(cachePath(config), 'cache.db');
      });

      test('keeps the profile\'s TUN and route choice', () {
        const profile =
            '{"inbounds": [{"type": "tun", "tag": "t", "stack": "gvisor"}], '
            '"route": {"auto_detect_interface": false}}';
        final config = build(profile, tun: true);

        expect(inbounds(config).first, {
          'type': 'tun',
          'tag': 't',
          'stack': 'gvisor',
        });
        expect(_decode(config)['route'], {'auto_detect_interface': false});
      });

      test('adds no TUN while the switch is off', () {
        expect(
          inbounds(
            build('{}'),
          ).where((inbound) => (inbound! as Map)['type'] == 'tun'),
          isEmpty,
        );
      });

      test('reads the switch at each build', () {
        var tun = false;
        final injection = SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          localInbounds: () => (tun: tun, mixedPort: 7890, allowLan: false),
        );
        String build() =>
            buildSingBoxConfig(profile: '{}', injection: injection).json;

        final off = build();
        tun = true;

        expect(build(), isNot(off));
      });
    });

    test('finds each connection\'s app for traffic statistics unless the '
        'profile decides', () {
      SingBoxConfig build(String profile, {bool findProcess = true}) =>
          buildSingBoxConfig(
            profile: profile,
            injection: SingBoxInjection(
              clashApiPort: 1,
              clashApiSecret: 's',
              findProcess: () => findProcess,
            ),
          );

      expect(_decode(build('{}'))['route'], {'find_process': true});
      expect(_decode(build('{"route": {"final": "proxy"}}'))['route'], {
        'final': 'proxy',
        'find_process': true,
      });
      expect(_decode(build('{"route": {"find_process": false}}'))['route'], {
        'find_process': false,
      });
      expect(_decode(build('{}', findProcess: false))['route'], isNull);
    });

    test('injects the Clash API, cache file and log level', () {
      final config = buildSingBoxConfig(
        profile: '{"log": {"timestamp": true}}',
        injection: const SingBoxInjection(
          clashApiPort: 12345,
          clashApiSecret: 's3cret',
          logLevel: 'debug',
          cacheFilePath: 'cache.db',
        ),
      );

      expect(config.clashApiController, '127.0.0.1:12345');
      expect(config.clashApiSecret, 's3cret');
      expect(_decode(config), {
        'log': {'timestamp': true, 'level': 'debug'},
        'experimental': {
          'clash_api': {
            'external_controller': '127.0.0.1:12345',
            'secret': 's3cret',
          },
          'cache_file': {'enabled': true, 'path': 'cache.db'},
        },
      });
    });

    test('writes only cache_file fields sing-box 1.14 accepts', () {
      Map<Object?, Object?> cacheFile(String profile) {
        final config = buildSingBoxConfig(
          profile: profile,
          injection: const SingBoxInjection(
            clashApiPort: 1,
            clashApiSecret: 's',
            cacheFilePath: 'cache.db',
          ),
        );
        return (_decode(config)['experimental']! as Map)['cache_file']! as Map;
      }

      expect(cacheFile('{}').keys.toSet(), {'enabled', 'path'});
      final kept = cacheFile(
        '{"experimental": {"cache_file": {"store_fakeip": true}}}',
      );
      expect(kept, {'store_fakeip': true, 'enabled': true, 'path': 'cache.db'});
      expect(kept.keys, everyElement(isIn(_cacheFileFields)));
    });

    test('the app wins over the profile and the override', () async {
      final merged = await scriptSingBoxProfile(
        profile: '''
{"experimental": {"clash_api": {"external_controller": "0.0.0.0:9090",
  "secret": "profile", "default_mode": "Rule"}}}''',
        override: '{"experimental": {"clash_api": {"secret": "override"}}}',
        runScript: handleEvaluate,
      );
      final config = buildSingBoxConfig(
        profile: merged.json,
        injection: _injection,
      );

      expect(_decode(config)['experimental'], {
        'clash_api': {
          'external_controller': '127.0.0.1:9090',
          'secret': 's',
          'default_mode': 'Rule',
        },
        'cache_file': {'enabled': true},
      });
    });

    test('a long profile is merged off the UI isolate while its script runs '
        'on it', () async {
      final profile = jsonEncode({
        'route': {
          'final': 'direct',
          'rules': [
            for (var i = 0; i < 4000; i++)
              {'domain': 'host$i.example.com', 'outbound': 'direct'},
          ],
        },
      });
      expect(profile.length, greaterThanOrEqualTo(singBoxOffloadChars));
      var scripts = 0;

      final merged = await scriptSingBoxProfile(
        profile: profile,
        override: '{"route": {"final": "proxy"}}',
        script: 'main',
        runScript: (script, config) async {
          scripts++;
          return {
            ...config,
            'log': {'level': 'warn'},
          };
        },
      );

      expect(scripts, 1);
      final config = jsonDecode(merged.json) as Map<String, Object?>;
      expect(config['log'], {'level': 'warn'});
      final route = config['route']! as Map<String, Object?>;
      expect(route['final'], 'proxy');
      expect(route['rules'], hasLength(4000));
    });

    test('applies the override onto the profile', () async {
      final merged = await scriptSingBoxProfile(
        profile: '{"route": {"final": "direct", "rules": [{"a": 1}]}}',
        override: '{"route": {"rules": [{"clash_mode": "Global"}]}}',
        runScript: handleEvaluate,
      );
      final config = buildSingBoxConfig(
        profile: merged.json,
        injection: _injection,
      );

      expect(_decode(config)['route'], {
        'final': 'direct',
        'rules': [
          {'clash_mode': 'Global'},
        ],
      });
      expect(config.clashModes, ['Rule', 'Global']);
      expect(config.hasModeSwitch, isTrue);
    });

    test('ignores a blank override', () async {
      final merged = await scriptSingBoxProfile(
        profile: '{}',
        override: ' ',
        runScript: handleEvaluate,
      );
      final config = buildSingBoxConfig(
        profile: merged.json,
        injection: _injection,
      );

      expect(config.hasModeSwitch, isFalse);
    });

    test('rejects an override that is not a JSON object', () async {
      await expectLater(
        scriptSingBoxProfile(
          profile: '{}',
          override: '[1]',
          runScript: handleEvaluate,
        ),
        throwsA(_kind(ProfileConfigError.overrideNotObject)),
      );
      await expectLater(
        scriptSingBoxProfile(
          profile: '{}',
          override: '{',
          runScript: handleEvaluate,
        ),
        throwsA(_kind(ProfileConfigError.overrideNotJson, isNotEmpty)),
      );
    });

    test('adds the platform TUN with the per-app lists', () {
      final config = buildSingBoxConfig(
        profile: '{"inbounds": [{"type": "mixed", "listen_port": 7890}]}',
        injection: const SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          platformTun: true,
          includePackages: ['org.example.a'],
        ),
      );

      expect(_decode(config)['inbounds'], [
        {
          'type': 'tun',
          'tag': singBoxTunTag,
          'address': ['172.19.0.1/30', 'fdfe:dcba:9876::1/126'],
          'auto_route': true,
          'strict_route': true,
          'include_package': ['org.example.a'],
        },
        {'type': 'mixed', 'listen_port': 7890},
      ]);
    });

    test('keeps the profile TUN and its per-app lists, adding the app\'s '
        'after them', () {
      final config = buildSingBoxConfig(
        profile: '''
{"inbounds": [{"type": "tun", "tag": "mine", "include_package": ["x"],
  "exclude_package": ["org.example.b"]}]}''',
        injection: const SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          platformTun: true,
          excludePackages: ['org.example.b', 'org.example.c'],
        ),
      );

      expect(_decode(config)['inbounds'], [
        {
          'type': 'tun',
          'tag': 'mine',
          'include_package': ['x'],
          'exclude_package': ['org.example.b', 'org.example.c'],
        },
      ]);
    });

    test('keeps the profile\'s per-app lists when the app adds none', () {
      final config = buildSingBoxConfig(
        profile: '''
{"inbounds": [{"type": "tun", "include_package": ["x"],
  "exclude_package": ["y"]}]}''',
        injection: const SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          platformTun: true,
        ),
      );

      expect(_decode(config)['inbounds'], [
        {
          'type': 'tun',
          'include_package': ['x'],
          'exclude_package': ['y'],
        },
      ]);
    });

    test('leaves the inbounds alone without a platform TUN', () {
      final config = buildSingBoxConfig(
        profile: '{"inbounds": [{"type": "tun"}]}',
        injection: _injection,
      );

      expect(_decode(config)['inbounds'], [
        {'type': 'tun'},
      ]);
    });

    group('DNS hijack', () {
      const hijack = {
        'inbound': [singBoxTunTag],
        'protocol': 'dns',
        'action': 'hijack-dns',
      };
      const sniff = {
        'inbound': [singBoxTunTag],
        'port': 53,
        'action': 'sniff',
        'sniffer': ['dns'],
      };

      Map<String, Object?> build(
        String profile, {
        bool hijackDns = true,
        bool platformTun = true,
        SingBoxLocalInbounds? local,
      }) => _decode(
        buildSingBoxConfig(
          profile: profile,
          injection: SingBoxInjection(
            clashApiPort: 1,
            clashApiSecret: 's',
            platformTun: platformTun,
            localInbounds: local == null ? null : () => local,
            hijackDns: () => hijackDns,
          ),
        ),
      );

      Object? rules(Map<String, Object?> config) =>
          (config['route'] as Map?)?['rules'];

      test('sniffs and hijacks the TUN\'s port 53 ahead of the profile\'s '
          'rules', () {
        final config = build(
          '{"route": {"rules": [{"action": "sniff"}], "final": "proxy"}}',
        );

        expect(config['route'], {
          'rules': [
            sniff,
            hijack,
            {'action': 'sniff'},
          ],
          'final': 'proxy',
        });
      });

      test('adds a route to a profile without one', () {
        expect(rules(build('{}')), [sniff, hijack]);
      });

      test('leaves a profile that hijacks DNS itself alone', () {
        const own = [
          {'action': 'sniff'},
          {'port': 53, 'action': 'hijack-dns'},
        ];
        final config = build(
          jsonEncode({
            'route': {'rules': own},
          }),
        );

        expect(rules(config), own);
      });

      test('adds nothing while the switch is off', () {
        expect(build('{}', hijackDns: false)['route'], isNull);
      });

      test('adds nothing to a run without a TUN', () {
        final config = build(
          '{}',
          platformTun: false,
          local: (tun: false, mixedPort: 7890, allowLan: false),
        );

        expect(config['route'], isNull);
      });

      test('hijacks the desktop TUN the switch adds', () {
        final config = build(
          '{}',
          platformTun: false,
          local: (tun: true, mixedPort: 7890, allowLan: false),
        );

        expect(rules(config), [sniff, hijack]);
      });

      test('names the profile\'s TUNs, tagging an untagged one with a free '
          'tag', () {
        final config = build(
          '{"inbounds": [{"type": "tun", "tag": "mine"}, '
          '{"type": "mixed", "tag": "$singBoxTunTag"}, {"type": "tun"}]}',
        );
        const tags = ['mine', '$singBoxTunTag-1'];

        expect((config['inbounds']! as List)[2], {
          'type': 'tun',
          'tag': '$singBoxTunTag-1',
        });
        expect(rules(config), [
          {...sniff, 'inbound': tags},
          {...hijack, 'inbound': tags},
        ]);
      });

      test('reads the switch at each build and settles it for an isolate', () {
        var on = false;
        final injection = SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          platformTun: true,
          hijackDns: () => on,
        );
        final settled = injection.settled();
        on = true;

        expect(settled.hijackDns!(), isFalse);
        expect(injection.settled().hijackDns!(), isTrue);
        expect(
          rules(
            _decode(buildSingBoxConfig(profile: '{}', injection: injection)),
          ),
          [sniff, hijack],
        );
      });
    });

    test('rejects inbounds that are not an array', () {
      expect(
        () => buildSingBoxConfig(
          profile: '{"inbounds": {}}',
          injection: const SingBoxInjection(
            clashApiPort: 1,
            clashApiSecret: 's',
            platformTun: true,
          ),
        ),
        throwsA(_kind(ProfileConfigError.inboundsNotList)),
      );
    });
  });

  group('scriptSingBoxProfile without a script', () {
    const profile = {
      'log': {'level': 'warn', 'timestamp': true},
      'outbounds': [
        {
          'type': 'selector',
          'tag': 'Proxy',
          'outbounds': ['auto', 'hk'],
        },
        {
          'type': 'urltest',
          'tag': 'auto',
          'outbounds': ['hk'],
        },
        {'type': 'vless', 'tag': 'hk'},
        {'type': 'direct', 'tag': 'direct'},
        {'type': 'block', 'tag': 'block'},
      ],
      'route': {
        'rules': [
          {'clash_mode': 'Direct', 'outbound': 'direct'},
          {'rule_set': 'cn', 'outbound': 'direct'},
        ],
        'final': 'Proxy',
      },
    };

    test('keeps the profile and counts what it holds', () async {
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        runScript: handleEvaluate,
      );

      expect(jsonDecode(merged.json), profile);
      expect(merged.counts, (groups: 2, proxies: 1, rules: 2, ruleSets: 0));
    });

    test('merges objects and replaces arrays from the override', () async {
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        runScript: handleEvaluate,
        override: jsonEncode({
          'log': {'level': 'debug'},
          'route': {
            'rules': [
              {'ip_is_private': true, 'outbound': 'direct'},
            ],
          },
        }),
      );
      final config = jsonDecode(merged.json) as Map<String, Object?>;

      expect(config['log'], {'level': 'debug', 'timestamp': true});
      expect(config['route'], {
        'rules': [
          {'ip_is_private': true, 'outbound': 'direct'},
        ],
        'final': 'Proxy',
      });
      expect(merged.counts.rules, 1);
    });

    test('a blank override changes nothing', () async {
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        override: '  ',
        runScript: handleEvaluate,
      );

      expect(jsonDecode(merged.json), profile);
    });

    test('rejects an override that is not a JSON object', () async {
      await expectLater(
        scriptSingBoxProfile(
          profile: '{}',
          override: '[1]',
          runScript: handleEvaluate,
        ),
        throwsA(_kind(ProfileConfigError.overrideNotObject)),
      );
      expect(
        () => parseSingBoxOverride('{'),
        throwsA(_kind(ProfileConfigError.overrideNotJson, isNotEmpty)),
      );
    });

    test('rejects a Clash profile', () async {
      await expectLater(
        scriptSingBoxProfile(
          profile: '{"proxy-groups": []}',
          runScript: handleEvaluate,
        ),
        throwsA(_kind(ProfileConfigError.clash)),
      );
    });
  });

  group('scriptSingBoxProfile', () {
    final engine = scriptEvaluator;
    late List<({String script, String config})> calls;
    const profile = {
      'outbounds': [
        {'type': 'direct', 'tag': 'direct'},
      ],
      'route': {'final': 'direct'},
    };

    setUp(() => calls = []);
    tearDown(() => scriptEvaluator = engine);

    void answerWith(String Function(Map<String, Object?> config) answer) {
      scriptEvaluator =
          ({required String script, required String config}) async {
            calls.add((script: script, config: config));
            return answer(jsonDecode(config) as Map<String, Object?>);
          };
    }

    test('without a script leaves the merged profile as it is', () async {
      answerWith((_) => throw StateError('no script should run'));

      final result = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        override: jsonEncode({
          'log': {'level': 'debug'},
        }),
        runScript: handleEvaluate,
      );

      expect(jsonDecode(result.json), {
        ...profile,
        'log': {'level': 'debug'},
      });
      expect(calls, isEmpty);
    });

    test(
      'hands the script the merged config and takes what it returns',
      () async {
        answerWith(
          (config) => jsonEncode({
            ...config,
            'outbounds': [
              ...config['outbounds']! as List,
              {'type': 'vless', 'tag': 'hk'},
            ],
          }),
        );

        final result = await scriptSingBoxProfile(
          profile: jsonEncode(profile),
          override: jsonEncode({
            'route': {'final': 'hk'},
          }),
          script: 'function main(config) { return config; }',
          runScript: handleEvaluate,
        );

        expect(calls.single.script, 'function main(config) { return config; }');
        expect(jsonDecode(calls.single.config), {
          ...profile,
          'route': {'final': 'hk'},
        });
        final config = jsonDecode(result.json) as Map<String, Object?>;
        expect(config['outbounds'], hasLength(2));
        expect(config['route'], {'final': 'hk'});
        expect(result.counts.proxies, 1);
      },
    );

    test(
      'the app still writes its own entries over what the script returned',
      () async {
        answerWith(
          (config) => jsonEncode({
            ...config,
            'experimental': {
              'clash_api': {'external_controller': '0.0.0.0:80', 'secret': ''},
            },
          }),
        );

        final scripted = await scriptSingBoxProfile(
          profile: jsonEncode(profile),
          script: 'main',
          runScript: handleEvaluate,
        );
        final config = _decode(
          buildSingBoxConfig(profile: scripted.json, injection: _injection),
        );

        expect((config['experimental']! as Map)['clash_api'], {
          'external_controller': '127.0.0.1:9090',
          'secret': 's',
        });
      },
    );

    test(
      'refuses a script that returns something other than an object',
      () async {
        answerWith((_) => '[1, 2, 3]');

        await expectLater(
          scriptSingBoxProfile(
            profile: jsonEncode(profile),
            script: 'main',
            runScript: handleEvaluate,
          ),
          throwsA(_kind(ProfileConfigError.scriptNotObject)),
        );
      },
    );

    test('reports a script that throws', () async {
      scriptEvaluator = ({required String script, required String config}) =>
          Future.error('Error: bad config\n    at main (eval_script:1:25)');

      await expectLater(
        scriptSingBoxProfile(
          profile: jsonEncode(profile),
          script: 'main',
          runScript: handleEvaluate,
        ),
        throwsA(
          _kind(
            ProfileConfigError.scriptFailed,
            startsWith('Error: bad config'),
          ),
        ),
      );
    });
  });

  test('newClashApiSecret is a random URL-safe token', () {
    final secret = newClashApiSecret(random: Random(1));

    expect(secret, matches(RegExp(r'^[A-Za-z0-9_-]{32}$')));
    expect(newClashApiSecret(), isNot(newClashApiSecret()));
  });

  test('pickLoopbackPort returns a usable port', () async {
    final port = await pickLoopbackPort();

    expect(port, inInclusiveRange(1, 65535));
  });

  group('a run the VPN service kept', () {
    test('reads back the Clash API and modes it was built with', () {
      const text = '{"route":{"rules":[{"clash_mode":"Direct"}]}}';
      final built = buildSingBoxConfig(profile: text, injection: _injection);

      final kept = runningSingBoxConfig(built.json)!;

      expect(kept.json, built.json);
      expect(kept.clashApiController, '127.0.0.1:9090');
      expect(kept.clashApiSecret, 's');
      expect(kept.clashModes, built.clashModes);
    });

    test('hands its Clash API to the injection of a new session', () {
      final built = buildSingBoxConfig(profile: '{}', injection: _injection);
      const other = SingBoxInjection(clashApiPort: 1, clashApiSecret: 'x');

      final taken = other.withClashApiOf(runningSingBoxConfig(built.json)!);

      expect(taken.clashApiPort, 9090);
      expect(taken.clashApiSecret, 's');
    });

    test('is nothing without a loopback Clash API', () {
      final built = buildSingBoxConfig(profile: '{}', injection: _injection);
      final remote = built.json.replaceFirst('127.0.0.1', '0.0.0.0');

      expect(runningSingBoxConfig(remote), isNull);
      expect(runningSingBoxConfig('{}'), isNull);
      expect(runningSingBoxConfig('not json'), isNull);
    });
  });

  group('a profile extension', () {
    const profile = {
      'outbounds': [
        {'type': 'direct', 'tag': 'direct'},
        {'type': 'socks', 'tag': 'proxy', 'server': '10.0.0.1'},
      ],
      'route': {
        'rules': [
          {'domain': 'own.test', 'outbound': 'direct'},
        ],
        'final': 'proxy',
      },
      'dns': {
        'servers': [
          {'type': 'local', 'tag': 'local'},
        ],
      },
    };

    test('keeps an addition sing-box would refuse for the page to save '
        'beside, and refuses anything but an object', () {
      const source = '{"outbounds": {}, "route": {"rules": [{"port": 53}]}}';
      final kept = editableSingBoxExtend(source);
      final saved = SingBoxAddition.outbounds.put(kept, [
        {'type': 'block', 'tag': 'reject'},
      ]);

      expect(saved, {
        'outbounds': [
          {'type': 'block', 'tag': 'reject'},
        ],
        'route': {
          'rules': [
            {'port': 53},
          ],
        },
      });
      expect(
        () => editableSingBoxExtend('{'),
        throwsA(_kind(ProfileConfigError.extendNotJson, isNotEmpty)),
      );
      expect(
        () => editableSingBoxExtend('[]'),
        throwsA(_kind(ProfileConfigError.extendNotObject)),
      );
    });

    test('puts rules ahead and other entries after, replacing a tag', () {
      final extended = extendSingBoxJson(profile, {
        'outbounds': [
          {'type': 'socks', 'tag': 'proxy', 'server': '10.0.0.2'},
          {'type': 'block', 'tag': 'reject'},
        ],
        'route': {
          'rules': [
            {'domain': 'added.test', 'outbound': 'reject'},
          ],
          'rule_set': [
            {'type': 'remote', 'tag': 'ads', 'url': 'https://a.test/ads.srs'},
          ],
        },
        'dns': {
          'rules': [
            {'domain': 'added.test', 'server': 'local'},
          ],
        },
      });

      expect(extended['outbounds'], [
        {'type': 'direct', 'tag': 'direct'},
        {'type': 'socks', 'tag': 'proxy', 'server': '10.0.0.2'},
        {'type': 'block', 'tag': 'reject'},
      ]);
      expect(extended['route'], {
        'rules': [
          {'domain': 'added.test', 'outbound': 'reject'},
          {'domain': 'own.test', 'outbound': 'direct'},
        ],
        'final': 'proxy',
        'rule_set': [
          {'type': 'remote', 'tag': 'ads', 'url': 'https://a.test/ads.srs'},
        ],
      });
      expect(extended['dns'], {
        'servers': [
          {'type': 'local', 'tag': 'local'},
        ],
        'rules': [
          {'domain': 'added.test', 'server': 'local'},
        ],
      });
      expect(profile['route'], containsPair('rules', hasLength(1)));
    });

    test('puts route rules after the profile\'s leading sniff, resolve and '
        'hijack-dns rules', () {
      final leading = [
        {'action': 'sniff'},
        {'protocol': 'dns', 'action': 'hijack-dns'},
        {'action': 'resolve'},
      ];
      final extended = extendSingBoxJson(
        {
          'route': {
            'rules': [
              ...leading,
              {'domain': 'own.test', 'outbound': 'direct'},
              {'action': 'sniff'},
            ],
          },
        },
        {
          'route': {
            'rules': [
              {'domain': 'added.test', 'outbound': 'direct'},
            ],
          },
        },
      );

      expect(SingBoxAddition.routeRules.of(extended), [
        ...leading,
        {'domain': 'added.test', 'outbound': 'direct'},
        {'domain': 'own.test', 'outbound': 'direct'},
        {'action': 'sniff'},
      ]);
    });

    test('adds an entry without a tag every time', () {
      final extended = extendSingBoxJson(profile, {
        'dns': {
          'servers': [
            {'type': 'local'},
          ],
        },
      });

      expect(SingBoxAddition.dnsServers.of(extended), hasLength(2));
    });

    test('runs after the script, which cannot see or drop it', () async {
      Map<String, Object?>? seen;
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        override: '{"route": {"final": "direct"}}',
        script: 'main',
        extend: '{"route": {"rules": [{"port": 53, "action": "hijack-dns"}]}}',
        runScript: (script, config) async {
          seen = config;
          return {...config, 'route': <String, Object?>{}};
        },
      );

      expect(SingBoxAddition.routeRules.of(seen!), hasLength(1));
      final config = jsonDecode(merged.json) as Map<String, Object?>;
      expect(config['route'], {
        'rules': [
          {'port': 53, 'action': 'hijack-dns'},
        ],
      });
      expect(merged.counts.rules, 1);
    });

    test('is put in off the UI isolate for a long profile', () async {
      final long = {
        ...profile,
        'route': {
          'rules': [
            for (var i = 0; i < 4000; i++)
              {'domain': 'host$i.example.com', 'outbound': 'direct'},
          ],
        },
      };

      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(long),
        extend: '{"outbounds": [{"type": "block", "tag": "reject"}]}',
        runScript: handleEvaluate,
      );

      final config = jsonDecode(merged.json) as Map<String, Object?>;
      expect(SingBoxAddition.outbounds.of(config).last['tag'], 'reject');
      expect(merged.counts.rules, 4000);
    });

    test('reaches the desktop and the Android run alike', () async {
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        override: '{"route": {"final": "direct"}}',
        extend: jsonEncode({
          'outbounds': [
            {'type': 'block', 'tag': 'reject'},
          ],
          'route': {
            'rules': [
              {'domain': 'added.test', 'outbound': 'reject'},
            ],
          },
        }),
        runScript: handleEvaluate,
      );
      final runs = {
        'desktop': SingBoxInjection(
          clashApiPort: 9090,
          clashApiSecret: 's',
          localInbounds: () => (tun: true, mixedPort: 7890, allowLan: false),
          findProcess: () => true,
        ),
        'android': const SingBoxInjection(
          clashApiPort: 9090,
          clashApiSecret: 's',
          platformTun: true,
        ),
      };

      for (final MapEntry(key: platform, value: injection) in runs.entries) {
        final config = _decode(
          buildSingBoxConfig(profile: merged.json, injection: injection),
        );
        final route = config['route']! as Map<String, Object?>;
        expect(
          SingBoxAddition.outbounds.of(config).last['tag'],
          'reject',
          reason: platform,
        );
        expect(
          SingBoxAddition.routeRules.of(config).first['domain'],
          'added.test',
          reason: platform,
        );
        expect(route['final'], 'direct', reason: platform);
        expect(
          (config['inbounds']! as List).first,
          containsPair('type', 'tun'),
          reason: platform,
        );
      }
    });

    test('a blank extension changes nothing', () async {
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(profile),
        extend: ' ',
        runScript: handleEvaluate,
      );

      expect(jsonDecode(merged.json), profile);
    });

    test('refuses anything but lists of objects at its paths', () {
      expect(
        () => parseSingBoxExtend('{'),
        throwsA(_kind(ProfileConfigError.extendNotJson, isNotEmpty)),
      );
      expect(
        () => parseSingBoxExtend('[]'),
        throwsA(_kind(ProfileConfigError.extendNotObject)),
      );
      expect(
        () => parseSingBoxExtend('{"route": {"rules": {}}}'),
        throwsA(_kind(ProfileConfigError.extendNotList, 'route.rules')),
      );
      expect(
        () => parseSingBoxExtend('{"outbounds": [1]}'),
        throwsA(_kind(ProfileConfigError.extendNotList, 'outbounds')),
      );
      expect(parseSingBoxExtend('{"log": {}}'), {'log': <String, Object?>{}});
    });

    test('edits one list at a time, dropping what it empties', () {
      const addition = SingBoxAddition.dnsRules;
      final rules = addition.parse('[{"domain": "a.test", "server": "local"}]');
      final extend = addition.put(const {}, rules);

      expect(extend, {
        'dns': {'rules': rules},
      });
      expect(addition.parse('  '), isEmpty);
      expect(addition.put(extend, const []), isEmpty);
      expect(
        () => addition.parse('{"domain": "a.test"}'),
        throwsA(_kind(ProfileConfigError.extendNotList, 'dns.rules')),
      );
      expect(
        () => addition.parse('['),
        throwsA(_kind(ProfileConfigError.extendNotJson)),
      );
    });
  });
}
