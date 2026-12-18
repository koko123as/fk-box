import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/controller.dart';
import 'package:mew_box/core/desktop/model.dart';
import 'package:mew_box/core/singbox/backend.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/core/singbox/engine.dart';
import 'package:mew_box/core/singbox/singbox_core_api.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_clash_server.dart';

final _cjk = RegExp(r'[\u4e00-\u9fff]');

const _profile = {
  'outbounds': [
    {'type': 'direct', 'tag': 'direct'},
  ],
};

final class _FakeEngine implements SingBoxEngine {
  @override
  final bool followsVpnService;

  /// What [run] answers: whether sing-box runs at once.
  bool runs;
  String? running;
  String? checkIssue;
  final runConfigs = <String>[];
  final checked = <String>[];
  var stops = 0;
  SingBoxRunningListener? listener;

  _FakeEngine({required this.followsVpnService, bool? runs})
    : runs = runs ?? !followsVpnService;

  @override
  Future<String?> check(String config) async {
    checked.add(config);
    return checkIssue;
  }

  @override
  Future<bool> run(String config) async {
    runConfigs.add(config);
    return runs;
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<String?> runningConfig() async => running;

  @override
  set onRunning(SingBoxRunningListener? listener) => this.listener = listener;
}

void main() {
  // Another file in the shared test isolate may have installed the test
  // binding, whose HttpClient answers every request with 400.
  setUpAll(() => HttpOverrides.global = null);

  late Directory directory;
  late SingBoxCoreApi api;
  late List<SingBoxConfig> readied;
  late int injections;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('mewbox_backend_test_');
    api = SingBoxCoreApi();
    readied = [];
    injections = 0;
  });

  tearDown(() async {
    await api.dispose();
    directory.deleteSync(recursive: true);
  });

  String write(String name, Object? content) {
    final file = File('${directory.path}/$name');
    file.writeAsStringSync(content is String ? content : jsonEncode(content));
    return file.path;
  }

  SingBoxBackend backend(
    _FakeEngine engine, {
    SingBoxReadyCheck? ready,
    String runConfig = 'config.json',
  }) {
    return SingBoxBackend(
      engine: engine,
      api: api,
      runConfigPath: () async => '${directory.path}/$runConfig',
      injection: () async {
        injections++;
        return const SingBoxInjection(
          clashApiPort: 9090,
          clashApiSecret: 'secret',
        );
      },
      ready: ready ?? (config) async => readied.add(config),
    );
  }

  group('desktop', () {
    test(
      'a patch that turns the TUN on runs the profile again with it',
      () async {
        final engine = _FakeEngine(followsVpnService: false);
        final subject = SingBoxBackend(
          engine: engine,
          api: api,
          runConfigPath: () async => '${directory.path}/config.json',
          injection: () async => SingBoxInjection(
            clashApiPort: 9090,
            clashApiSecret: 'secret',
            localInbounds: () => api.localInbounds,
          ),
          ready: (config) async => readied.add(config),
        );
        await subject.start();
        write('config.json', _profile);
        await subject.applyProfile(null);
        await subject.startEngine();

        await api.patchConfig(
          const ConfigPatch(tun: TunPatchArg(enable: true), mixedPort: 7890),
        );
        await api.patchConfig(
          const ConfigPatch(tun: TunPatchArg(enable: true), mixedPort: 7890),
        );

        expect(engine.runConfigs, hasLength(2));
        List<Object?> typesOf(String config) => [
          for (final inbound in (jsonDecode(config) as Map)['inbounds'] as List)
            (inbound as Map)['type'],
        ];
        expect(typesOf(engine.runConfigs.first), ['mixed']);
        expect(typesOf(engine.runConfigs.last), ['tun', 'mixed']);
      },
    );

    test('traffic statistics switched on while sing-box runs reach its next '
        'config, and the same config is not run twice', () async {
      final engine = _FakeEngine(followsVpnService: false);
      var statistics = false;
      final subject = SingBoxBackend(
        engine: engine,
        api: api,
        runConfigPath: () async => '${directory.path}/config.json',
        injection: () async => SingBoxInjection(
          clashApiPort: 9090,
          clashApiSecret: 'secret',
          findProcess: () => statistics,
        ),
        ready: (config) async => readied.add(config),
      );
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);
      await subject.startEngine();

      statistics = true;
      await api.reinject();
      await api.reinject();

      Object? findProcessOf(String config) =>
          ((jsonDecode(config) as Map)['route'] as Map?)?['find_process'];
      expect(engine.runConfigs, hasLength(2));
      expect(findProcessOf(engine.runConfigs.first), isNull);
      expect(findProcessOf(engine.runConfigs.last), isTrue);
    });

    test('a profile applied while sing-box runs is waited for and attached '
        'under a secret the instance it replaces does not answer', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);
      await subject.startEngine();
      write('config.json', {
        ..._profile,
        'log': {'disabled': true},
      });

      await subject.applyProfile(null);

      expect(readied, hasLength(2));
      final secrets = readied.map((config) => config.clashApiSecret).toSet();
      expect(secrets, hasLength(2));
      final ran = jsonDecode(engine.runConfigs.last) as Map;
      expect(
        (ran['experimental'] as Map)['clash_api'],
        containsPair('secret', readied.last.clashApiSecret),
      );
    });

    test(
      'a long profile is built off the UI isolate as it would be on it',
      () async {
        final engine = _FakeEngine(followsVpnService: false);
        final subject = backend(engine);
        await subject.start();
        final long = {
          ..._profile,
          'route': {
            'rules': [
              for (var i = 0; i < 4000; i++)
                {'domain': 'host$i.example.com', 'outbound': 'direct'},
            ],
          },
        };
        final source = jsonEncode(long);
        expect(source.length, greaterThanOrEqualTo(singBoxOffloadChars));
        write('config.json', source);

        await subject.applyProfile(null);

        const injection = SingBoxInjection(
          clashApiPort: 9090,
          clashApiSecret: 'secret',
        );
        expect(
          subject.config?.json,
          buildSingBoxConfig(profile: source, injection: injection).json,
        );
      },
    );

    test('start launches nothing until a profile runs', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);

      final result = await subject.start();

      expect(result.outcome, CoreLifecycleOutcome.applied);
      expect(engine.runConfigs, isEmpty);
      expect(api.isAttached, isFalse);
      expect(engine.listener, isNotNull);
    });

    test('a second start is coalesced', () async {
      final subject = backend(_FakeEngine(followsVpnService: false));
      await subject.start();

      final result = await subject.start();

      expect(result.outcome, CoreLifecycleOutcome.coalesced);
      expect(subject.lifecycleRevision, 2);
    });

    test('a profile runs once the app listens, then attaches', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);

      await subject.applyProfile(null);
      expect(engine.runConfigs, isEmpty);
      expect(subject.config, isNotNull);

      await subject.startEngine();

      final run = jsonDecode(engine.runConfigs.single) as Map;
      expect(run['experimental'], containsPair('clash_api', isA<Map>()));
      expect(readied.single, same(subject.config));
      expect(api.isAttached, isTrue);
    });

    test('stopping the engine stops sing-box and detaches', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);
      await subject.startEngine();

      await subject.stopEngine();

      expect(engine.stops, 1);
      expect(api.isAttached, isFalse);
    });

    test('a new profile while running reloads on the same port', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.startEngine();
      await subject.applyProfile(null);

      await subject.applyProfile(write('next.json', {'outbounds': []}));

      expect(engine.runConfigs, hasLength(2));
      expect(injections, 1);
      final controllers = readied.map((config) => config.clashApiController);
      expect(controllers.toSet(), {'127.0.0.1:9090'});
    });

    test('an empty profile stops sing-box', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.startEngine();
      await subject.applyProfile(null);

      await subject.applyProfile(write('empty.json', ''));

      expect(subject.config, isNull);
      expect(engine.stops, 1);
      expect(api.isAttached, isFalse);
    });

    test('a profile that is not sing-box JSON fails with its kind', () async {
      final subject = backend(_FakeEngine(followsVpnService: false));
      await subject.start();

      await expectLater(
        subject.applyProfile(write('clash.json', 'proxies: []')),
        throwsA(
          isA<ProfileConfigException>().having(
            (error) => error.kind,
            'kind',
            ProfileConfigError.notJson,
          ),
        ),
      );
    });

    test('a sing-box that never answers is stopped', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(
        engine,
        ready: (_) async => throw const MessageException('timeout'),
      );
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);

      await expectLater(
        subject.startEngine(),
        throwsA(isA<MessageException>()),
      );
      expect(engine.stops, 1);
      expect(api.isAttached, isFalse);
    });

    test('an exit on its own detaches and reports a crash', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);
      await subject.startEngine();
      final crashes = <String>[];
      subject.crashes.listen(crashes.add);

      engine.listener!(false, 'sing-box 意外退出（退出码 1）');
      await pumpEventQueue();

      expect(api.isAttached, isFalse);
      expect(crashes, ['sing-box 意外退出（退出码 1）']);
    });

    test('restart stops the process', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();

      final result = await subject.restart();

      expect(result.outcome, CoreLifecycleOutcome.applied);
      expect(engine.stops, 1);
    });

    test('close stops sing-box and lets go of the API', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      expect(api.host, same(subject));

      await subject.close();

      expect(engine.stops, 1);
      expect(engine.listener, isNull);
      expect(api.host, isNull);
      await expectLater(subject.start(), throwsStateError);
    });

    test('a stop reads the usage sing-box still holds before it lets go of '
        'the API', () async {
      final server = await FakeClashServer.start();
      addTearDown(server.close);
      var up = 100;
      server.on('GET', '/connections', (_) {
        final start = DateTime.now().add(const Duration(minutes: 1));
        return (
          status: 200,
          body: {
            'uploadTotal': up,
            'downloadTotal': 0,
            'connections': [
              {
                'id': 'a',
                'start': start.toIso8601String(),
                'upload': up,
                'download': 0,
                'chains': ['direct'],
                'metadata': {'host': 'www.example.com'},
              },
            ],
          },
        );
      });
      final engine = _FakeEngine(followsVpnService: false);
      final subject = SingBoxBackend(
        engine: engine,
        api: api,
        runConfigPath: () async => '${directory.path}/config.json',
        injection: () async => SingBoxInjection(
          clashApiPort: int.parse(server.controller.split(':').last),
          clashApiSecret: server.secret,
        ),
        ready: (config) async => readied.add(config),
      );
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);
      await subject.startEngine();
      await api.ackUsage((await api.takeUsage()).id);

      up = 160;
      await subject.stopEngine();

      expect(engine.stops, 1);
      expect(api.isAttached, isFalse);
      final last = await api.takeUsage();
      expect(last.entries.single.up, 60);
    });
  });

  group('Android', () {
    test('a profile goes to the VPN service at once', () async {
      final engine = _FakeEngine(followsVpnService: true);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);

      await subject.applyProfile(null);

      final run = jsonDecode(engine.runConfigs.single) as Map;
      expect(run['experimental'], isA<Map>());
      expect(api.isAttached, isFalse);
    });

    test('the API attaches as the VPN service starts sing-box', () async {
      final engine = _FakeEngine(followsVpnService: true);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);

      engine.listener!(true, null);
      await pumpEventQueue();
      expect(api.isAttached, isTrue);

      engine.listener!(false, null);
      await pumpEventQueue();
      expect(api.isAttached, isFalse);
    });

    test('a reload of a running sing-box attaches at once', () async {
      final engine = _FakeEngine(followsVpnService: true, runs: true);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);

      await subject.applyProfile(null);

      expect(api.isAttached, isTrue);
    });

    test('a start reaches the run the VPN service kept', () async {
      const held = SingBoxInjection(clashApiPort: 41000, clashApiSecret: 'k');
      final kept = buildSingBoxConfig(
        profile: jsonEncode(_profile),
        injection: held,
      );
      final engine = _FakeEngine(followsVpnService: true, runs: true)
        ..running = kept.json;
      final subject = backend(engine);

      await subject.start();
      await pumpEventQueue();

      expect(engine.runConfigs, isEmpty);
      expect(api.isAttached, isTrue);
      expect(readied.single.clashApiController, '127.0.0.1:41000');
      expect(readied.single.clashApiSecret, 'k');

      write('config.json', _profile);
      await subject.applyProfile(null);
      final reapplied =
          (jsonDecode(engine.runConfigs.single) as Map)['experimental'] as Map;
      expect(reapplied['clash_api'], {
        'external_controller': '127.0.0.1:41000',
        'secret': 'k',
      });
    });

    test('a run the tile starts after the session began is attached on '
        'its own Clash API', () async {
      const held = SingBoxInjection(clashApiPort: 41000, clashApiSecret: 'k');
      final kept = buildSingBoxConfig(
        profile: jsonEncode(_profile),
        injection: held,
      );
      final engine = _FakeEngine(followsVpnService: true);
      final subject = backend(engine);
      await subject.start();
      await pumpEventQueue();
      expect(subject.config, isNull);

      engine.running = kept.json;
      engine.listener!(true, null);
      await pumpEventQueue();

      expect(api.isAttached, isTrue);
      expect(readied.single.clashApiController, '127.0.0.1:41000');
      expect(readied.single.clashApiSecret, 'k');
      expect(subject.config?.json, kept.json);
    });

    test('a run on another config than the session built is attached on '
        'the one the service runs', () async {
      const held = SingBoxInjection(clashApiPort: 41000, clashApiSecret: 'k');
      final kept = buildSingBoxConfig(
        profile: jsonEncode(_profile),
        injection: held,
      );
      final engine = _FakeEngine(followsVpnService: true);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);

      engine.running = kept.json;
      engine.listener!(true, null);
      await pumpEventQueue();

      expect(readied.single.clashApiController, '127.0.0.1:41000');
      expect(api.isAttached, isTrue);
    });

    test('a run whose Clash API is late is tried again', () async {
      final kept = buildSingBoxConfig(
        profile: jsonEncode(_profile),
        injection: const SingBoxInjection(
          clashApiPort: 41000,
          clashApiSecret: 'k',
        ),
      );
      final engine = _FakeEngine(followsVpnService: true)..running = kept.json;
      var tries = 0;
      final subject = SingBoxBackend(
        engine: engine,
        api: api,
        runConfigPath: () async => '${directory.path}/config.json',
        injection: () async =>
            const SingBoxInjection(clashApiPort: 9090, clashApiSecret: 's'),
        ready: (config) async {
          if (++tries == 1) throw const MessageException('late');
        },
        attachBackoff: Duration.zero,
      );

      await subject.start();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await pumpEventQueue();

      expect(tries, 2);
      expect(api.isAttached, isTrue);
    });

    test('a run that never answers is given up after the last try', () async {
      final kept = buildSingBoxConfig(
        profile: jsonEncode(_profile),
        injection: const SingBoxInjection(
          clashApiPort: 41000,
          clashApiSecret: 'k',
        ),
      );
      final engine = _FakeEngine(followsVpnService: true)..running = kept.json;
      var tries = 0;
      final subject = SingBoxBackend(
        engine: engine,
        api: api,
        runConfigPath: () async => '${directory.path}/config.json',
        injection: () async =>
            const SingBoxInjection(clashApiPort: 9090, clashApiSecret: 's'),
        ready: (config) async {
          tries++;
          throw const MessageException('never');
        },
        attachBackoff: Duration.zero,
      );

      await subject.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await pumpEventQueue();

      expect(tries, 3);
      expect(api.isAttached, isFalse);
      expect(engine.stops, 0);
    });

    test('a run given up on is reached again as the app comes back', () async {
      final kept = buildSingBoxConfig(
        profile: jsonEncode(_profile),
        injection: const SingBoxInjection(
          clashApiPort: 41000,
          clashApiSecret: 'k',
        ),
      );
      final engine = _FakeEngine(followsVpnService: true)..running = kept.json;
      var answers = false;
      var tries = 0;
      final subject = SingBoxBackend(
        engine: engine,
        api: api,
        runConfigPath: () async => '${directory.path}/config.json',
        injection: () async =>
            const SingBoxInjection(clashApiPort: 9090, clashApiSecret: 's'),
        ready: (config) async {
          tries++;
          if (!answers) throw const MessageException('slow');
        },
        attachBackoff: Duration.zero,
      );
      await subject.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await pumpEventQueue();
      expect(api.isAttached, isFalse);

      answers = true;
      subject.reattach();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await pumpEventQueue();

      expect(tries, 4);
      expect(api.isAttached, isTrue);
    });

    test('reattaching while attached tries nothing', () async {
      final engine = _FakeEngine(followsVpnService: true, runs: true);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);
      expect(api.isAttached, isTrue);

      subject.reattach();
      await pumpEventQueue();

      expect(readied, hasLength(1));
    });

    test('a start with no run kept attaches nothing', () async {
      final engine = _FakeEngine(followsVpnService: true);
      final subject = backend(engine);

      await subject.start();
      await pumpEventQueue();

      expect(api.isAttached, isFalse);
      expect(subject.config, isNull);
    });

    test('restart keeps sing-box running with the VPN service', () async {
      final engine = _FakeEngine(followsVpnService: true, runs: true);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);
      await subject.applyProfile(null);

      await subject.restart();

      expect(engine.stops, 0);
      expect(api.isAttached, isFalse);
    });
  });

  group('profile check', () {
    late AppLocalizations en;

    setUp(() => en = loadAppLocalizations(const Locale('en')));

    test('a sing-box profile the engine accepts has no issue', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      final path = write('profile.json', _profile);

      expect(await subject.validateProfile(path), isEmpty);
      expect(jsonDecode(engine.checked.single), _profile);
    });

    test('what the engine rejects is the issue', () async {
      final engine = _FakeEngine(followsVpnService: false)
        ..checkIssue = 'unknown outbound type';
      final subject = backend(engine);

      final issues = await subject.validateProfile(
        write('profile.json', _profile),
      );

      expect(
        issues.single.message,
        en.configCheckFailedTip('unknown outbound type'),
      );
    });

    test('a Clash config is refused before the engine sees it', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);

      final issues = await subject.validateProfile(
        write('clash.json', {'proxies': []}),
      );

      expect(issues.single.message, en.clashProfileUnsupportedTip);
      expect(engine.checked, isEmpty);
    });

    test('an empty or missing file is an empty config', () async {
      final subject = backend(_FakeEngine(followsVpnService: false));

      final empty = await subject.validateProfile(write('empty.json', ' '));
      final missing = await subject.validateProfile('${directory.path}/none');

      expect(empty.single.message, en.emptyTip(en.profile));
      expect(missing.single.message, en.emptyTip(en.profile));
      expect(empty.single.message, isNot(contains(_cjk)));
    });

    test('text that is not UTF-8 is refused', () async {
      final subject = backend(_FakeEngine(followsVpnService: false));
      final file = File('${directory.path}/binary.json')
        ..writeAsBytesSync([0xff, 0xfe, 0x00]);

      final issues = await subject.validateProfile(file.path);

      expect(issues.single.message, en.profileNotUtf8Tip);
    });
  });

  group('through the Core API', () {
    test('applyConfig applies the run config', () async {
      final engine = _FakeEngine(followsVpnService: false);
      final subject = backend(engine);
      await subject.start();
      write('config.json', _profile);

      await api.applyConfig(options: const CoreOptionsArg(testUrl: ''));
      await api.startEngine();

      expect(subject.config, isNotNull);
      expect(engine.runConfigs, hasLength(1));
      expect(api.isAttached, isTrue);

      await api.stopEngine();
      expect(api.isAttached, isFalse);
    });

    test('validateConfig checks the profile', () async {
      final en = loadAppLocalizations(const Locale('en'));
      backend(_FakeEngine(followsVpnService: false));

      final issues = await api.validateConfig(write('bad.json', '{'));

      expect(
        issues.single.message,
        allOf(startsWith(en.profileNotJsonTip('')), isNot(contains(_cjk))),
      );
    });
  });

  test('a Clash API that never answers fails in the app\'s language', () async {
    final en = loadAppLocalizations(const Locale('en'));
    final port = await pickLoopbackPort();
    final config = SingBoxConfig(
      json: '{}',
      clashApiController: '127.0.0.1:$port',
      clashApiSecret: 'secret',
      clashModes: const [],
    );

    await expectLater(
      waitForSingBoxClashApi(
        config,
        timeout: Duration.zero,
        interval: const Duration(milliseconds: 1),
      ),
      throwsA(
        isA<MessageException>().having(
          (error) => error.message,
          'message',
          allOf(en.coreStartTimeoutTip, isNot(contains(_cjk))),
        ),
      ),
    );
  });

  test('the controller reaches the sing-box backend', () {
    final subject = backend(_FakeEngine(followsVpnService: false));
    final controller = CoreController.scoped(subject);

    expect(controller.androidService, isNull);
    expect(controller.api, same(api));
  });
}
