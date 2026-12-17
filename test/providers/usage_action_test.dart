import 'dart:async';

import 'package:drift/native.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/database/usage.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/plugins/service.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/config.dart';
import 'package:mew_box/providers/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../helpers/core_mocks.dart';

final _slot = DateTime(2026, 3, 1, 23, 45);

UsageBatch _batch(int id, {int up = 1}) => UsageBatch(
  id: id,
  entries: [
    UsageEntry(
      slot: _slot.millisecondsSinceEpoch,
      app: 'browser',
      domain: 'example.com',
      host: 'a.example.com',
      node: 'HK',
      direct: false,
      up: up,
      down: 2,
    ),
  ],
);

class _FailingBatch extends UsageDatabase {
  _FailingBatch(this.failing) : super(NativeDatabase.memory());

  int failing;

  @override
  Future<void> ingest(int batch, List<UsageSample> samples) {
    if (batch == failing) {
      throw StateError('no disk');
    }
    return super.ingest(batch, samples);
  }
}

class _ServiceCalls {
  final methods = <String>[];

  Future<Object?> handle(MethodCall call) async {
    methods.add(call.method);
    return null;
  }
}

class _ExitSystemAction extends SystemAction {
  Future<void> endCore() => closeCore();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CoreMocks mocks;
  late ProviderContainer container;
  late List<UsageBatch> waiting;

  UsageAction action() => container.read(usageActionProvider.notifier);

  Future<int> stored() async {
    final hours = await usageDatabase.hours(20260301);
    return hours.values.fold<int>(0, (sum, hour) => sum + hour.up);
  }

  List<Override> overrides({required bool separate}) => [
    coreHandlerProvider.overrideWithValue(mocks.controller),
    separateCoreProvider.overrideWithValue(separate),
    systemActionProvider.overrideWith(_ExitSystemAction.new),
  ];

  setUp(() {
    usageDatabase = UsageDatabase(NativeDatabase.memory());
    mocks = coreMocks();
    waiting = [];
    when(() => mocks.api.takeUsage()).thenAnswer((_) async {
      return waiting.isEmpty ? const UsageBatch() : waiting.first;
    });
    when(() => mocks.api.ackUsage(any())).thenAnswer((invocation) async {
      waiting.removeWhere(
        (batch) => batch.id == invocation.positionalArguments.single,
      );
    });
    when(() => mocks.api.stopUsage()).thenAnswer((_) async {});
    when(() => mocks.api.readySession).thenReturn(1);
    when(() => mocks.backend.close()).thenAnswer(
      (_) async => const CoreLifecycleResult(
        revision: 1,
        outcome: CoreLifecycleOutcome.applied,
      ),
    );
    container = ProviderContainer(overrides: overrides(separate: true));
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
  });

  tearDown(() async {
    container.dispose();
    await usageDatabase.close();
  });

  test('a batch is acked only once it is stored', () async {
    waiting = [_batch(7, up: 5)];
    when(() => mocks.api.ackUsage(any())).thenAnswer((_) async {
      expect(await stored(), 5);
    });

    await action().collect();

    verify(() => mocks.api.ackUsage(7)).called(1);
    verify(() => mocks.api.takeUsage()).called(1);
  });

  test('a batch that cannot be stored stays with the Core', () async {
    waiting = [_batch(7)];
    await usageDatabase.close();
    usageDatabase = UsageDatabase(
      NativeDatabase.memory(setup: (_) => throw StateError('no disk')),
    );

    await action().collect();

    verifyNever(() => mocks.api.ackUsage(any()));
  });

  test('an empty batch is not acked', () async {
    await action().collect();

    verifyNever(() => mocks.api.ackUsage(any()));
  });

  test('without a connected Core nothing is asked', () async {
    container.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;

    await action().collect();

    verifyNever(() => mocks.api.takeUsage());
  });

  test(
    'the last collection also takes what followed a left over batch',
    () async {
      waiting = [_batch(7, up: 5), _batch(8, up: 6)];

      await action().collectLast();

      expect(await stored(), 11);
    },
  );

  test('a Core that does not answer does not hold its end', () async {
    when(
      () => mocks.api.takeUsage(),
    ).thenAnswer((_) => Completer<UsageBatch>().future);

    await action().collectLast().timeout(usageLastTimeout * 3);
  });

  test('the Core is collected before it is closed', () async {
    waiting = [_batch(7)];
    final exit =
        container.read(systemActionProvider.notifier) as _ExitSystemAction;

    await exit.endCore();

    verifyInOrder([() => mocks.api.ackUsage(7), () => mocks.backend.close()]);
  });

  test('ending the recording keeps what was counted', () async {
    waiting = [_batch(7, up: 5)];

    await action().end();

    expect(await stored(), 5);
    verifyInOrder([() => mocks.api.ackUsage(7), () => mocks.api.stopUsage()]);
  });

  test('ending takes twice, since the first may only answer a batch left '
      'over', () async {
    waiting = [_batch(7, up: 5), _batch(8, up: 6)];

    await action().end();

    expect(await stored(), 11);
    verify(() => mocks.api.stopUsage()).called(1);
  });

  test(
    'closing the switch takes a last time and stops whatever came of it',
    () async {
      container.read(appSettingProvider.notifier).value = container
          .read(appSettingProvider)
          .copyWith(trafficStatistics: false);
      waiting = [_batch(7, up: 5)];

      await action().end();

      expect(await stored(), 5);
      verifyInOrder([() => mocks.api.ackUsage(7), () => mocks.api.stopUsage()]);

      await usageDatabase.close();
      usageDatabase = _FailingBatch(8);
      waiting = [_batch(8)];
      clearInteractions(mocks.api);

      await action().end();

      verify(() => mocks.api.stopUsage()).called(1);
    },
  );

  test('a step in flight ends before the data is cleared, and no later one '
      'starts', () async {
    final answer = Completer<UsageBatch>();
    when(() => mocks.api.takeUsage()).thenAnswer((_) => answer.future);
    final step = action().collect();
    await pumpEventQueue();

    var closed = false;
    final closing = action().close().then((_) => closed = true);
    await pumpEventQueue();
    expect(closed, isFalse);
    answer.complete(_batch(7, up: 5));
    await step;
    await closing;
    clearInteractions(mocks.api);
    await action().collect();

    expect(await stored(), 5);
    verifyNever(() => mocks.api.takeUsage());
  });

  test('a stop is sent without taking, even with the switch off', () async {
    container.read(appSettingProvider.notifier).value = container
        .read(appSettingProvider)
        .copyWith(trafficStatistics: false);
    waiting = [_batch(7, up: 5)];

    await action().stop();

    verify(() => mocks.api.stopUsage()).called(1);
    verifyNever(() => mocks.api.takeUsage());
    container.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
    clearInteractions(mocks.api);
    await action().stop();
    verifyNever(() => mocks.api.stopUsage());
  });

  test('without a service the Core is asked as it was', () async {
    waiting = [_batch(7, up: 5)];

    await action().collect();

    expect(await stored(), 5);
  });

  group('on Android', () {
    late _ServiceCalls service;

    setUp(() {
      service = _ServiceCalls();
      container.updateOverrides(overrides(separate: false));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = Service().methodChannel;
      messenger.setMockMethodCallHandler(channel, service.handle);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    });

    test('a collect stores what sing-box counted', () async {
      waiting = [_batch(9, up: 6)];

      await action().collect();

      expect(await stored(), 6);
      expect(waiting, isEmpty);
      expect(service.methods, isEmpty);
    });

    test(
      'turning the recording off takes what was counted and has sing-box '
      'count from nothing, so the time it was off is never counted',
      () async {
        waiting = [_batch(9, up: 6)];

        await action().end();

        expect(await stored(), 6);
        verify(() => mocks.api.stopUsage()).called(1);
        await action().stop();
        verify(() => mocks.api.stopUsage()).called(1);
        expect(service.methods, isEmpty);
      },
    );

    test('the last take before an exit asks sing-box', () async {
      waiting = [_batch(9, up: 6)];

      await action().collectLast();

      expect(await stored(), 6);
      expect(service.methods, isEmpty);
    });
  });
}
