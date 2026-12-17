import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/singbox/usage_meter.dart';
import 'package:flutter_test/flutter_test.dart';

final _since = DateTime.utc(2026, 12, 17, 8);
final _now = DateTime.utc(2026, 12, 17, 9);

JsonMap _connection(
  String id, {
  required int up,
  required int down,
  String processPath = 'com.example.browser (10086)',
  String host = 'www.example.com',
  List<String> chains = const ['hk', 'Proxy'],
  DateTime? start,
}) => {
  'id': id,
  'upload': up,
  'download': down,
  'start': (start ?? _since.add(const Duration(minutes: 1))).toIso8601String(),
  'chains': chains,
  'metadata': {
    'processPath': processPath,
    'host': host,
    'destinationIP': '203.0.113.7',
  },
};

JsonMap _snapshot(List<JsonMap> connections, {int? up, int? down}) => {
  'connections': connections,
  'uploadTotal':
      up ?? connections.fold<int>(0, (s, c) => s + (c['upload'] as int)),
  'downloadTotal':
      down ?? connections.fold<int>(0, (s, c) => s + (c['download'] as int)),
};

Map<String, (int, int)> _byApp(List<UsageEntry> entries) {
  final sums = <String, (int, int)>{};
  for (final entry in entries) {
    final (up, down) = sums[entry.app] ?? (0, 0);
    sums[entry.app] = (up + entry.up, down + entry.down);
  }
  return sums;
}

void main() {
  late ConnectionUsageMeter meter;

  setUp(() => meter = ConnectionUsageMeter(since: _since));

  test('a new connection counts whole, then only what it moved since', () {
    final first = meter.take(
      _snapshot([_connection('a', up: 10, down: 20)]),
      _now,
    );
    expect(_byApp(first), {'com.example.browser': (10, 20)});
    final entry = first.single;
    expect(entry.domain, 'example.com');
    expect(entry.host, 'www.example.com');
    expect(entry.node, 'hk');
    expect(entry.direct, isFalse);
    expect(entry.slot, _now.millisecondsSinceEpoch);

    final next = meter.take(
      _snapshot([_connection('a', up: 15, down: 50)]),
      _now,
    );
    expect(_byApp(next), {'com.example.browser': (5, 30)});

    expect(
      meter.take(_snapshot([_connection('a', up: 15, down: 50)]), _now),
      isEmpty,
    );
  });

  test('a closed connection is counted once, and what it moved after the '
      'last set counts under no app', () {
    meter.take(_snapshot([_connection('a', up: 10, down: 10)]), _now);
    final closed = meter.take(_snapshot([], up: 14, down: 10), _now);
    expect(_byApp(closed), {'': (4, 0)});
    expect(meter.take(_snapshot([], up: 14, down: 10), _now), isEmpty);
  });

  test('a counter that went back is a new count', () {
    meter.take(_snapshot([_connection('a', up: 100, down: 100)]), _now);
    final reset = meter.take(
      _snapshot([_connection('a', up: 3, down: 4)]),
      _now,
    );
    expect(_byApp(reset), {'com.example.browser': (3, 4)});
  });

  test('a restarted core counts its connections from nothing', () {
    meter.take(_snapshot([_connection('a', up: 500, down: 500)]), _now);
    final restarted = meter.take(
      _snapshot([_connection('b', up: 7, down: 9)]),
      _now,
    );
    expect(_byApp(restarted), {'com.example.browser': (7, 9)});
  });

  test('connections open before the meter count from the first set', () {
    final old = _since.subtract(const Duration(hours: 1));
    expect(
      meter.take(
        _snapshot([_connection('a', up: 900, down: 900, start: old)]),
        _now,
      ),
      isEmpty,
    );
    final next = meter.take(
      _snapshot([_connection('a', up: 901, down: 905, start: old)]),
      _now,
    );
    expect(_byApp(next), {'com.example.browser': (1, 5)});
  });

  test('apps are summed, and owners map to package, process or nothing', () {
    final entries = meter.take(
      _snapshot([
        _connection('a', up: 1, down: 1),
        _connection('b', up: 2, down: 2, host: 'cdn.example.com'),
        _connection('c', up: 4, down: 4, processPath: '/usr/bin/curl (root)'),
        _connection('d', up: 8, down: 8, processPath: '10123'),
        _connection(
          'e',
          up: 16,
          down: 16,
          processPath: r'C:\Program Files\App\app.exe',
          host: '',
          chains: ['direct'],
        ),
      ]),
      _now,
    );
    expect(_byApp(entries), {
      'com.example.browser': (3, 3),
      'curl': (4, 4),
      '': (8, 8),
      'app.exe': (16, 16),
    });
    final direct = entries.singleWhere((entry) => entry.app == 'app.exe');
    expect(direct.direct, isTrue);
    expect(direct.domain, isEmpty);
    expect(direct.host, '203.0.113.7');
  });

  test('a site is the registrable part of a host name', () {
    expect(usageSiteOf('www.example.com'), 'example.com');
    expect(usageSiteOf('a.b.example.co.uk'), 'example.co.uk');
    expect(usageSiteOf('www.example.com.cn'), 'example.com.cn');
    expect(usageSiteOf('localhost'), 'localhost');
    expect(usageSiteOf('203.0.113.7'), isEmpty);
    expect(usageSiteOf('2001:db8::1'), isEmpty);
    expect(usageSiteOf(''), isEmpty);
  });
}
