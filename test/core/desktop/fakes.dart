import 'dart:async';

import 'package:mew_box/core/desktop/model.dart';

final class FakeProcessLease implements CoreProcessLease {
  @override
  final String sessionId;

  @override
  final CoreProcessOwner owner;

  @override
  final int pid;

  CoreProcessStopResult stopResult;

  /// What a forced stop answers; the plain [stopResult] when null.
  CoreProcessStopResult? forceStopResult;
  Object? forceStopError;
  Object? stopError;
  final List<({Duration timeout, bool force})> stops = [];
  Completer<void>? stopGate;
  final Completer<void> _stopStarted = Completer<void>();
  int stopCount = 0;

  FakeProcessLease({
    required this.owner,
    required this.pid,
    this.sessionId = '0123456789abcdef0123456789abcdef',
    this.stopResult = const CoreProcessStopResult(exitConfirmed: true),
  });

  Future<void> get stopStarted => _stopStarted.future;

  @override
  Future<CoreProcessStopResult> stop(
    Duration timeout, {
    bool force = false,
  }) async {
    stopCount++;
    stops.add((timeout: timeout, force: force));
    if (!_stopStarted.isCompleted) {
      _stopStarted.complete();
    }
    await stopGate?.future;
    if (force) {
      final error = forceStopError;
      if (error != null) {
        Error.throwWithStackTrace(error, StackTrace.current);
      }
      return forceStopResult ?? stopResult;
    }
    final error = stopError;
    if (error != null) {
      Error.throwWithStackTrace(error, StackTrace.current);
    }
    return stopResult;
  }
}
