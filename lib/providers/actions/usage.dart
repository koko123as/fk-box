part of '../action.dart';

const usageLastTimeout = Duration(seconds: 1);

/// sing-box lists open connections only, so what closes between two reads
/// counts under no app; reads this often keep that small.
const usageSampleInterval = Duration(seconds: 15);

@Riverpod(keepAlive: true)
class UsageAction extends _$UsageAction {
  Future<void> _queue = Future.value();
  bool _closed = false;

  /// A close accepted and not yet delivered: no take is sent before it.
  bool _stopOwed = false;

  @override
  void build() {}

  /// One answer holds only part of what the Core has, and a moving connection never empties it.
  Future<void> collect() => _enqueue(_collect);

  Future<void> collectLast() => _enqueue(
    _takeTwice,
  ).timeout(usageLastTimeout, onTimeout: () {});

  /// Connected as the close is accepted, the two takes end the recording.
  Future<void> end() {
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      return stop();
    }
    var ran = false;
    return _enqueue(() async {
      ran = true;
      try {
        await _collect(closing: true);
        await _collect(closing: true);
      } finally {
        _stopOwed = true;
        await _deliverStop();
      }
    }).whenComplete(() {
      _stopOwed = _stopOwed || !ran;
    });
  }

  Future<void> stop() {
    _stopOwed = true;
    return _enqueue(_deliverStop);
  }

  Future<void> close() => _queue = _queue.then((_) => _closed = true);

  /// The first may only answer a batch left over from before.
  Future<void> _takeTwice() async {
    await _collect();
    await _collect();
  }

  Future<void> _enqueue(Future<void> Function() step) {
    return _queue = _queue.then((_) async {
      if (_closed ||
          !ref.mounted ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        return;
      }
      try {
        await step();
      } catch (error) {
        commonPrint.log(
          'usage collection failed: ${compactError(error)}',
          logLevel: coreFailureLogLevel(error),
        );
      }
    });
  }

  Future<void> _collect({bool closing = false}) async {
    await _deliverStop();
    final api = ref.read(coreHandlerProvider).api;
    if (!(closing || ref.read(appSettingProvider).trafficStatistics)) {
      return;
    }
    final batch = await api.takeUsage();
    if (batch.id != 0) {
      await usageDatabase.ingest(batch.id, _samples(batch));
      await api.ackUsage(batch.id);
    }
  }

  Future<void> _deliverStop() async {
    if (!_stopOwed) {
      return;
    }
    _stopOwed = false;
    try {
      await ref.read(coreHandlerProvider).api.stopUsage();
    } catch (_) {
      _stopOwed = true;
      rethrow;
    }
  }
}

List<UsageSample> _samples(UsageBatch batch) => [
  for (final entry in batch.entries)
    UsageSample(
      slot: DateTime.fromMillisecondsSinceEpoch(entry.slot, isUtc: true),
      app: entry.app,
      domain: entry.domain,
      host: entry.host,
      node: entry.node,
      direct: entry.direct,
      up: entry.up,
      down: entry.down,
    ),
];
