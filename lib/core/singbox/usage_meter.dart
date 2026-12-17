import 'package:mew_box/core/api/dto.dart';

import 'clash_api.dart';
import 'clash_mapping.dart';

typedef _Seen = ({UsageKey key, int up, int down});

/// The names one connection's bytes are counted under.
typedef UsageKey = ({
  String app,
  String domain,
  String host,
  String node,
  bool direct,
});

const _unknown = (app: '', domain: '', host: '', node: '', direct: false);

final _address = RegExp(r'^[0-9.]+$|:');

const _secondLevels = {'ac', 'co', 'com', 'edu', 'gov', 'net', 'org'};

/// The registrable part of [host], as a short list of second levels guesses
/// it, or empty for an address.
String usageSiteOf(String host) {
  if (host.isEmpty || _address.hasMatch(host)) return '';
  final labels = host.toLowerCase().split('.');
  if (labels.length <= 2) return labels.join('.');
  final keep =
      labels.last.length == 2 &&
          _secondLevels.contains(labels[labels.length - 2])
      ? 3
      : 2;
  return labels.sublist(labels.length - keep).join('.');
}

UsageKey usageKeyOf(JsonMap json) {
  final metadata = clashObject(json['metadata'] ?? const <String, Object?>{});
  final name = metadata['host'] as String? ?? '';
  final address = metadata['destinationIP'] as String? ?? '';
  final chains = [
    for (final tag in json['chains'] as List? ?? const []) '$tag',
  ];
  final node = chains.isEmpty ? '' : chains.first;
  return (
    app: usageAppOf(metadata['processPath'] as String? ?? ''),
    domain: usageSiteOf(name),
    host: name.isEmpty ? address : name,
    node: node,
    direct: node.toLowerCase() == 'direct',
  );
}

int _moved(int now, int before) => now >= before ? now - before : now;

/// Turns the sets of open connections sing-box answers into what each app
/// moved between two of them.
///
/// sing-box lists open connections only, so the bytes a connection moved after
/// the last set and before it closed, and those of one that opened and closed
/// between two sets, are found only in the totals; they are counted under no
/// name. Connections already open in the first set that started before [since]
/// were counted by an earlier run of the app, or by none, and count from there.
final class ConnectionUsageMeter {
  ConnectionUsageMeter({DateTime? since}) : _since = since ?? DateTime.now();

  final DateTime _since;
  Map<String, _Seen>? _last;
  ({int up, int down})? _totals;

  List<UsageEntry> take(JsonMap snapshot, DateTime now) {
    final last = _last;
    final current = <String, _Seen>{};
    final sums = <UsageKey, ({int up, int down})>{};
    var named = (up: 0, down: 0);
    void add(UsageKey key, int up, int down) {
      if (up <= 0 && down <= 0) return;
      final sum = sums[key] ?? (up: 0, down: 0);
      sums[key] = (up: sum.up + up, down: sum.down + down);
    }

    for (final item in snapshot['connections'] as List? ?? const []) {
      final json = clashObject(item);
      final id = json['id'];
      if (id is! String) continue;
      final seen = (
        key: usageKeyOf(json),
        up: json['upload'] as int? ?? 0,
        down: json['download'] as int? ?? 0,
      );
      current[id] = seen;
      final before = last?[id];
      if (before == null && last == null && _startedBefore(json)) continue;
      final up = _moved(seen.up, before?.up ?? 0);
      final down = _moved(seen.down, before?.down ?? 0);
      named = (up: named.up + up, down: named.down + down);
      add(seen.key, up, down);
    }
    final totals = (
      up: snapshot['uploadTotal'] as int? ?? 0,
      down: snapshot['downloadTotal'] as int? ?? 0,
    );
    final lastTotals = _totals;
    if (last != null && lastTotals != null) {
      final up = _moved(totals.up, lastTotals.up) - named.up;
      final down = _moved(totals.down, lastTotals.down) - named.down;
      add(_unknown, up < 0 ? 0 : up, down < 0 ? 0 : down);
    }
    _last = current;
    _totals = totals;
    final slot = now.toUtc().millisecondsSinceEpoch;
    return [
      for (final MapEntry(:key, :value) in sums.entries)
        UsageEntry(
          slot: slot,
          app: key.app,
          domain: key.domain,
          host: key.host,
          node: key.node,
          direct: key.direct,
          up: value.up,
          down: value.down,
        ),
    ];
  }

  bool _startedBefore(JsonMap json) {
    final start = DateTime.tryParse(json['start'] as String? ?? '');
    return start == null || start.isBefore(_since);
  }
}
