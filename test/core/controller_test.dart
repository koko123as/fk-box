import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/core/api/mapping.dart';
import 'package:mew_box/core/api/model_api.dart';
import 'package:mew_box/core/controller.dart';
import 'package:mew_box/core/desktop/model.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' show isWithin;

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';

const _options = CoreOptions(testUrl: 'http://x.com');

const _applied = CoreLifecycleResult(
  revision: 1,
  outcome: CoreLifecycleOutcome.applied,
);

void main() {
  late CoreMocks mocks;
  late CoreController controller;
  late MockCoreApi api;

  setUpAll(() {
    registerFallbackValue(const ConfigPatch());
    registerFallbackValue(const CoreOptionsArg(testUrl: ''));
    registerFallbackValue(<JsonMap>[]);
  });

  setUp(() {
    mocks = coreMocks();
    controller = mocks.controller;
    api = mocks.api;
  });

  group('lifecycle methods', () {
    test('start, restart, and close delegate to the backend', () async {
      final backend = mocks.backend;
      when(backend.start).thenAnswer((_) async => _applied);
      when(backend.restart).thenAnswer((_) async => _applied);
      when(backend.close).thenAnswer((_) async => _applied);

      expect(await controller.start(), same(_applied));
      expect(await controller.restart(), same(_applied));
      expect(await controller.close(), same(_applied));

      verify(backend.start).called(1);
      verify(backend.restart).called(1);
      verify(backend.close).called(1);
    });

    test('crashes come from the backend', () {
      final crashes = StreamController<String>.broadcast();
      addTearDown(crashes.close);
      when(() => mocks.backend.crashes).thenAnswer((_) => crashes.stream);

      expectLater(controller.crashes, emits('core done'));
      crashes.add('core done');
    });
  });

  group('init', () {
    late Directory home;

    setUp(() async {
      home = Directory.systemTemp.createTempSync('controller_init_test');
      await useAppPaths(home);
    });

    tearDown(() => home.deleteSync(recursive: true));

    test('hands the home directory and SDK level to the Core', () async {
      when(
        () => api.init(
          home: any(named: 'home'),
          sdkInt: any(named: 'sdkInt'),
        ),
      ).thenAnswer((_) async {});

      await controller.init(34);

      verify(() => api.init(home: home.path, sdkInt: 34)).called(1);
    });

    test('surfaces what the Core refuses', () async {
      when(
        () => api.init(
          home: any(named: 'home'),
          sdkInt: any(named: 'sdkInt'),
        ),
      ).thenThrow(const CoreMethodException(code: 'busy', message: 'busy'));

      await expectLater(
        controller.init(34),
        throwsA(isA<CoreMethodException>()),
      );
    });
  });

  group('config methods', () {
    test('validateConfig reports the first issue', () async {
      when(() => api.validateConfig('/path')).thenAnswer(
        (_) async => const [
          IssueInfo(message: 'bad'),
          IssueInfo(message: 'worse'),
        ],
      );

      expect(await controller.validateConfig('/path'), 'bad');
      verify(() => api.validateConfig('/path')).called(1);
    });

    test('validateConfig is null for a valid config', () async {
      when(() => api.validateConfig('/path')).thenAnswer((_) async => const []);

      expect(await controller.validateConfig('/path'), isNull);
    });

    test('validateConfigWithData validates a temporary copy', () async {
      final home = Directory.systemTemp.createTempSync('validate_data_test');
      addTearDown(() => home.deleteSync(recursive: true));
      await useAppPaths(home);
      String? validated;
      when(() => api.validateConfig(any())).thenAnswer((invocation) async {
        validated = invocation.positionalArguments.single as String;
        expect(File(validated!).readAsStringSync(), 'a: 1');
        return const [IssueInfo(message: 'bad')];
      });

      expect(await controller.validateConfigWithData('a: 1'.codeUnits), 'bad');
      expect(File(validated!).existsSync(), isFalse);
    });

    test('validateConfigWithData keeps its copy inside the home directory, '
        'which is all an elevated Core may read', () async {
      final home = Directory.systemTemp.createTempSync('validate_home_test');
      final system = Directory.systemTemp.createTempSync('validate_temp_test');
      addTearDown(() {
        home.deleteSync(recursive: true);
        system.deleteSync(recursive: true);
      });
      await useAppPaths(home, temp: system);
      String? validated;
      when(() => api.validateConfig(any())).thenAnswer((invocation) async {
        validated = invocation.positionalArguments.single as String;
        return const [];
      });

      await controller.validateConfigWithData('a: 1'.codeUnits);

      expect(isWithin(home.path, validated!), isTrue);
    });

    test('updateConfig hands the patch to the Core', () async {
      const patch = ConfigPatch(mixedPort: 7890, mode: 'global');
      when(() => api.patchConfig(any())).thenAnswer((_) async => 1);

      await controller.updateConfig(patch);

      verify(() => api.patchConfig(patch)).called(1);
    });

    group('setupConfig', () {
      void stubApply() {
        when(
          () => api.applyConfig(
            profilePath: any(named: 'profilePath'),
            overlay: any(named: 'overlay'),
            selection: any(named: 'selection'),
            options: any(named: 'options'),
            host: any(named: 'host'),
          ),
        ).thenAnswer((_) async => const []);
      }

      test('applies the profile with its overlay and selection', () async {
        stubApply();
        const params = SetupParams(
          base: SetupBase(path: '/p.yaml', overlay: {'mode': 'global'}),
          selectedMap: {'G': 'P'},
          options: _options,
        );

        await controller.setupConfig(params: params);

        verify(
          () => api.applyConfig(
            profilePath: '/p.yaml',
            overlay: {'mode': 'global'},
            selection: {'G': 'P'},
            options: any(
              named: 'options',
              that: isA<CoreOptionsArg>().having(
                (options) => options.testUrl,
                'testUrl',
                'http://x.com',
              ),
            ),
          ),
        ).called(1);
      });

      test('hands the host settings on with the apply', () async {
        stubApply();
        const host = {'secret': 's', 'hostCredential': 'h:s'};

        await controller.setupConfig(
          params: const SetupParams(
            selectedMap: {},
            options: _options,
            host: host,
          ),
        );

        verify(
          () => api.applyConfig(
            profilePath: null,
            overlay: null,
            selection: const {},
            options: any(named: 'options'),
            host: host,
          ),
        ).called(1);
      });

      test('applies the config in the home directory without a base', () async {
        stubApply();

        await controller.setupConfig(
          params: const SetupParams(selectedMap: {}, options: _options),
        );

        verify(
          () => api.applyConfig(
            profilePath: null,
            overlay: null,
            selection: const {},
            options: any(named: 'options'),
          ),
        ).called(1);
      });

      test('waits for asynchronous preload', () async {
        const params = SetupParams(selectedMap: {}, options: _options);
        final preloadCompleter = Completer<void>();
        final events = <String>[];
        when(
          () => api.applyConfig(
            profilePath: any(named: 'profilePath'),
            overlay: any(named: 'overlay'),
            selection: any(named: 'selection'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) {
          events.add('setup');
          return Future.value(const []);
        });

        var applied = false;
        final setupFuture = controller.setupConfig(
          params: params,
          preloadInvoke: () async {
            events.add('preload');
            await preloadCompleter.future;
          },
          onApplied: () => applied = true,
        );
        var completed = false;
        unawaited(setupFuture.then((_) => completed = true));
        await Future<void>.delayed(Duration.zero);

        expect(events, ['setup', 'preload']);
        expect(completed, isFalse);
        expect(applied, isFalse);

        preloadCompleter.complete();
        await setupFuture;
        expect(completed, isTrue);
        expect(applied, isTrue);
      });

      test('surfaces what the Core refuses', () async {
        when(
          () => api.applyConfig(
            profilePath: any(named: 'profilePath'),
            overlay: any(named: 'overlay'),
            selection: any(named: 'selection'),
            options: any(named: 'options'),
          ),
        ).thenThrow(const CoreMethodException(code: 'rejected', message: 'x'));

        await expectLater(
          controller.setupConfig(
            params: const SetupParams(selectedMap: {}, options: _options),
          ),
          throwsA(isA<CoreMethodException>()),
        );
      });

      test(
        'surfaces the apply error directly when preload is present',
        () async {
          when(
            () => api.applyConfig(
              profilePath: any(named: 'profilePath'),
              overlay: any(named: 'overlay'),
              selection: any(named: 'selection'),
              options: any(named: 'options'),
            ),
          ).thenAnswer(
            (_) async => throw const CoreMethodException(
              code: 'rejected',
              message: 'bad',
            ),
          );

          var applied = false;
          await expectLater(
            controller.setupConfig(
              params: const SetupParams(selectedMap: {}, options: _options),
              preloadInvoke: () async {},
              onApplied: () => applied = true,
            ),
            throwsA(
              isA<CoreMethodException>().having(
                (e) => e.message,
                'message',
                'bad',
              ),
            ),
          );
          expect(applied, isFalse);
        },
      );

      test(
        'prefers the apply error when both apply and preload fail and logs the preload failure',
        () async {
          final logs = <String>[];
          final print = debugPrint;
          debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
          addTearDown(() => debugPrint = print);
          when(
            () => api.applyConfig(
              profilePath: any(named: 'profilePath'),
              overlay: any(named: 'overlay'),
              selection: any(named: 'selection'),
              options: any(named: 'options'),
            ),
          ).thenAnswer(
            (_) async => throw const CoreMethodException(
              code: 'rejected',
              message: 'apply failed',
            ),
          );

          var applied = false;
          await expectLater(
            controller.setupConfig(
              params: const SetupParams(selectedMap: {}, options: _options),
              preloadInvoke: () async => throw StateError('preload failed'),
              onApplied: () => applied = true,
            ),
            throwsA(
              isA<CoreMethodException>().having(
                (e) => e.message,
                'message',
                'apply failed',
              ),
            ),
          );
          expect(applied, isFalse);
          expect(
            logs,
            contains(
              '[APP] preload failed alongside config apply: Bad state: preload failed',
            ),
          );
        },
      );

      test(
        'surfaces the preload error directly and signals onApplied when apply succeeds',
        () async {
          stubApply();

          var applied = false;
          await expectLater(
            controller.setupConfig(
              params: const SetupParams(selectedMap: {}, options: _options),
              preloadInvoke: () async => throw StateError('preload failed'),
              onApplied: () => applied = true,
            ),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                'preload failed',
              ),
            ),
          );
          expect(applied, isTrue);
        },
      );
    });
  });

  group('profile queries', () {
    late Directory home;

    setUp(() async {
      home = Directory.systemTemp.createTempSync('controller_profile_test');
      await useAppPaths(home);
    });

    tearDown(() => home.deleteSync(recursive: true));

    Future<String> profilePath(int id) => appPath.getProfilePath('$id');

    test('getProfileOutbounds lists the outbounds of the JSON', () async {
      File(await profilePath(7))
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'outbounds': [
              {'type': 'selector', 'tag': 'G'},
              {'type': 'shadowsocks', 'tag': 'a'},
            ],
            'endpoints': [
              {'type': 'wireguard', 'tag': 'wg'},
            ],
          }),
        );

      expect(await controller.getProfileOutbounds(7), {
        'proxies': [
          {'name': 'a', 'type': 'shadowsocks'},
          {'name': 'wg', 'type': 'wireguard'},
        ],
        'proxy-groups': [
          {'name': 'G', 'type': 'selector'},
        ],
      });
    });

    test('getProfileOutbounds is empty without a readable profile', () async {
      expect(await controller.getProfileOutbounds(8), {
        'proxies': <Map<String, String>>[],
        'proxy-groups': <Map<String, String>>[],
      });
    });
  });

  group('model views of the API', () {
    test('getMemoryStats reads the resident size', () async {
      when(
        () => api.stats(),
      ).thenAnswer((_) async => const CoreStats(rss: 2048));

      expect((await api.getMemoryStats()).rss, 2048);
    });

    test('a delay result is read as a delay', () {
      final delay = delayOf(
        const DelayResult(name: 'P1', url: 'test.com', value: 100),
      );

      expect(delay.name, 'P1');
      expect(delay.value, 100);
    });
  });
}
