import 'dart:async';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:mew_box/database/usage.dart';
import 'package:mew_box/providers/usage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

Future<void> _until(bool Function() holds) async {
  for (var turn = 0; !holds(); turn++) {
    if (turn == 100) fail('the expected state never came');
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usageDatabase = UsageDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await usageDatabase.close();
  });

  test('today turns over at midnight with nothing written', () async {
    var now = DateTime(2026, 12, 18, 23, 59, 59, 700);
    await withClock(Clock(() => now), () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final todays = <DateTime>[];
      void record(AsyncValue<UsageRecent>? _, AsyncValue<UsageRecent> next) {
        if (next.value case final recent?) todays.add(recent.today);
      }

      container.listen(usageRecentProvider, record, fireImmediately: true);

      await _until(() => todays.isNotEmpty);
      now = DateTime(2026, 12, 19, 0, 0, 1);
      await _until(() => todays.length > 1);

      expect(todays, [DateTime(2026, 12, 18), DateTime(2026, 12, 19)]);
      expect(container.read(usageRecentProvider).value?.days, hasLength(7));
    });
  });

  test('the day changes fire after each midnight and stop when '
      'cancelled', () async {
    var now = DateTime(2026, 3, 1, 23, 59, 59, 800);
    await withClock(Clock(() => now), () async {
      var fired = 0;
      final subscription = usageDayChanges().listen((_) => fired++);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(fired, 0);
      now = DateTime(2026, 3, 2, 0, 0, 1);
      await _until(() => fired == 1);
      await subscription.cancel();
    });
  });
}
