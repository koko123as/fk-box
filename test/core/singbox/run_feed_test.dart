import 'dart:async';

import 'package:mew_box/core/singbox/run_feed.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Client {
  static final made = <_Client>[];

  final String name;
  final feed = StreamController<String>();

  _Client(this.name) {
    made.add(this);
  }

  Future<void> close() => feed.close();
}

void main() {
  late StreamController<void> changes;
  _Client? current;
  late List<String> opened;

  setUp(() {
    changes = StreamController<void>.broadcast();
    current = null;
    opened = [];
  });

  tearDown(() async {
    await changes.close();
    for (final client in _Client.made) {
      await client.close();
    }
    _Client.made.clear();
  });

  Stream<String> follow({String Function()? stopped}) => followRuns(
    changes: changes.stream,
    current: () => current,
    open: (_Client client) {
      opened.add(client.name);
      return client.feed.stream;
    },
    stopped: stopped,
  );

  test('a feed stays idle until a run starts, then follows it', () async {
    final values = <String>[];
    final watching = follow().listen(values.add);
    await pumpEventQueue();
    expect(values, isEmpty);
    expect(opened, isEmpty);

    final first = current = _Client('first');
    changes.add(null);
    await pumpEventQueue();
    first.feed.add('a');
    await pumpEventQueue();
    await watching.cancel();

    expect(opened, ['first']);
    expect(values, ['a']);
  });

  test('a stop cuts the run off; the next run opens anew', () async {
    final values = <String>[];
    current = _Client('first');
    final watching = follow(stopped: () => 'stopped').listen(values.add);
    await pumpEventQueue();

    current = null;
    changes.add(null);
    await pumpEventQueue();
    final second = current = _Client('second');
    changes.add(null);
    await pumpEventQueue();
    second.feed.add('b');
    await pumpEventQueue();
    await watching.cancel();

    expect(opened, ['first', 'second']);
    expect(values, ['stopped', 'b']);
  });

  test('a change that keeps the run opens nothing again', () async {
    current = _Client('only');
    final watching = follow().listen((_) {});
    await pumpEventQueue();

    changes.add(null);
    changes.add(null);
    await pumpEventQueue();
    await watching.cancel();

    expect(opened, ['only']);
  });

  test('a paused feed holds the run it follows', () async {
    final client = current = _Client('paused');
    final values = <String>[];
    final watching = follow().listen(values.add);
    await pumpEventQueue();

    watching.pause();
    client.feed.add('held');
    await pumpEventQueue();
    expect(values, isEmpty);
    expect(client.feed.isPaused, isTrue);

    watching.resume();
    await pumpEventQueue();
    await watching.cancel();

    expect(values, ['held']);
  });
}
