import 'dart:async';
import 'dart:isolate';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';

import 'core_api.dart';
import 'dto.dart';
import 'mapping.dart';
import 'proxy_book.dart';

/// Persistent worker isolate that owns [ProxyBook] and builds sorted display
/// groups incrementally off the UI isolate.
class ProxyWorker {
  Isolate? _isolate;
  ReceivePort? _receivePort;
  SendPort? _sendPort;
  var _needsReset = false;
  var _closed = false;
  var _nextId = 0;

  final List<Object> _queued = [];
  final Map<int, Completer<List<Group>?>> _pending = {};
  final Map<String, Group> _published = {};

  void Function(Object error)? onFailed;

  /// Called after a build the worker answered with groups.
  void Function()? onBuilt;

  void apply(ProxyUpdate update) {
    if (_closed) {
      return;
    }
    if (_needsReset) {
      if (update is! ProxiesReset) {
        return;
      }
      _needsReset = false;
    }
    _enqueue(update);
  }

  Future<List<Group>?> build({
    required ProxiesSortType sortType,
    required DelayMap delayMap,
    required Map<String, String> selectedMap,
    required String defaultTestUrl,
  }) {
    if (_closed || _needsReset) {
      return Future.value(null);
    }
    final id = ++_nextId;
    final completer = Completer<List<Group>?>();
    _pending[id] = completer;
    _enqueue((
      id: id,
      sortType: sortType,
      delayMap: delayMap,
      selectedMap: selectedMap,
      defaultTestUrl: defaultTestUrl,
    ));
    return completer.future;
  }

  void close() {
    if (_closed) {
      return;
    }
    _closed = true;
    _queued.clear();
    _published.clear();
    for (final completer in _pending.values) {
      completer.complete(null);
    }
    _pending.clear();
    _sendPort?.send(null);
    _sendPort = null;
    _receivePort?.close();
    _receivePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
  }

  void _enqueue(Object message) {
    final sendPort = _sendPort;
    if (sendPort != null) {
      sendPort.send(message);
      return;
    }
    _queued.add(message);
    if (_receivePort == null) {
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    final receivePort = ReceivePort();
    _receivePort = receivePort;
    receivePort.listen(_onMessage);
    try {
      final isolate = await Isolate.spawn(
        _workerMain,
        receivePort.sendPort,
        onError: receivePort.sendPort,
        onExit: receivePort.sendPort,
        debugName: 'ProxyWorker',
      );
      if (_closed || _receivePort != receivePort) {
        isolate.kill(priority: Isolate.immediate);
        return;
      }
      _isolate = isolate;
    } catch (error, stackTrace) {
      if (_closed || _receivePort != receivePort) {
        return;
      }
      _failWorker(error, stackTrace);
    }
  }

  void _failWorker(Object error, StackTrace stackTrace) {
    _needsReset = true;
    _queued.clear();
    _published.clear();
    _sendPort = null;
    _receivePort?.close();
    _receivePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    final pending = List<Completer<List<Group>?>>.of(_pending.values);
    _pending.clear();
    for (final completer in pending) {
      completer.completeError(error, stackTrace);
    }
    onFailed?.call(error);
  }

  void _onMessage(Object? message) {
    if (_closed) {
      return;
    }
    if (message is SendPort) {
      _sendPort = message;
      for (final item in _queued) {
        message.send(item);
      }
      _queued.clear();
      return;
    }
    if (message is _BuildResponse) {
      final groups = _applyResponse(message);
      _pending.remove(message.id)!.complete(groups);
      if (groups != null) {
        onBuilt?.call();
      }
      return;
    }
    if (message is _BuildError) {
      _pending
          .remove(message.id)!
          .completeError(message.error, message.stackTrace);
      return;
    }
    if (message is _WorkerError) {
      _failWorker(message.error, message.stackTrace);
      return;
    }
    if (message is List && message.length == 2) {
      final stack = message[1];
      _failWorker(
        StateError('${message[0]}'),
        stack is String ? StackTrace.fromString(stack) : StackTrace.current,
      );
      return;
    }
    if (message == null) {
      _failWorker(
        StateError('ProxyWorker isolate exited unexpectedly'),
        StackTrace.current,
      );
    }
  }

  // _published mirrors the worker's _sent 1:1 over the FIFO SendPort.
  List<Group>? _applyResponse(_BuildResponse response) {
    final order = response.order;
    if (order == null) {
      _published.clear();
      return null;
    }
    final updatedByName = {
      for (final group in response.updated) group.name: group,
    };
    final nextPublished = <String, Group>{};
    final result = <Group>[];
    for (final name in order) {
      final group = updatedByName[name] ?? _published[name]!;
      nextPublished[name] = group;
      result.add(group);
    }
    _published
      ..clear()
      ..addAll(nextPublished);
    return result;
  }
}

typedef _BuildRequest = ({
  int id,
  ProxiesSortType sortType,
  DelayMap delayMap,
  Map<String, String> selectedMap,
  String defaultTestUrl,
});

typedef _BuildResponse = ({
  int id,
  List<String>? order,
  List<Group> updated,
});

typedef _BuildError = ({int id, Object error, StackTrace stackTrace});

typedef _WorkerError = ({Object error, StackTrace stackTrace});

void _workerMain(SendPort replyPort) {
  final commands = ReceivePort();
  replyPort.send(commands.sendPort);
  final state = _ProxyWorkerState();
  commands.listen((message) {
    if (message == null) {
      commands.close();
      return;
    }
    if (message is ProxyUpdate) {
      try {
        state.apply(message);
      } catch (error, stackTrace) {
        try {
          replyPort.send((error: error, stackTrace: stackTrace));
        } finally {
          commands.close();
        }
      }
      return;
    }
    if (message is _BuildRequest) {
      try {
        replyPort.send(state.build(message));
      } catch (error, stackTrace) {
        replyPort.send((id: message.id, error: error, stackTrace: stackTrace));
      }
    }
  });
}

final class _ProxyWorkerState {
  final _book = ProxyBook();
  final Map<String, Group> _unsorted = {};
  final Map<String, Group> _sent = {};
  ProxiesSortType? _lastSortType;

  void apply(ProxyUpdate update) {
    switch (update) {
      case ProxiesReset():
        _book.apply(update);
        _unsorted.clear();
        _sent.clear();
    }
  }

  _BuildResponse build(_BuildRequest request) {
    final order = _book.order;
    if (order.isEmpty) {
      _sent.clear();
      _lastSortType = null;
      return (
        id: request.id,
        order: null,
        updated: const <Group>[],
      );
    }

    final rebuiltMembers = <String>{};
    _reconcileUnsorted(order, rebuiltMembers);

    final orderedNames = <String>[];
    for (final name in order) {
      if (_unsorted.containsKey(name)) {
        orderedNames.add(name);
      }
    }

    final sortedByName = _sortGroups(request, orderedNames, rebuiltMembers);
    final updated = <Group>[];
    final nextSent = <String, Group>{};

    for (final name in orderedNames) {
      final prevSent = _sent[name];
      final candidate = sortedByName[name];

      final reuseAll =
          candidate == null ||
          (prevSent != null &&
              !rebuiltMembers.contains(name) &&
              _sameProxyIdentities(prevSent.all, candidate.all));
      if (reuseAll) {
        nextSent[name] = prevSent!;
        continue;
      }

      nextSent[name] = candidate;
      updated.add(candidate);
    }

    _sent
      ..clear()
      ..addAll(nextSent);
    _lastSortType = request.sortType;

    return (
      id: request.id,
      order: orderedNames,
      updated: updated,
    );
  }

  void _reconcileUnsorted(List<String> order, Set<String> rebuiltMembers) {
    final nodeCache = <String, Proxy>{};
    Proxy? memberOf(String name) {
      if (nodeCache[name] case final cached?) {
        return cached;
      }
      if (_book.nodeOf(name) case final node?) {
        return nodeCache[name] = Proxy(
          name: node.name,
          type: node.type,
          providerName: node.provider,
        );
      }
      return switch (_book.groupOf(name)) {
        final group? => Proxy(
          name: group.name,
          type: group.type,
          now: group.now,
        ),
        null => null,
      };
    }

    final activeNames = <String>{};
    for (final name in order) {
      final info = _book.groupOf(name);
      if (info == null) {
        _dropUnsorted(name);
        continue;
      }
      if (!_unsorted.containsKey(name)) {
        final built = groupOf(info, memberOf);
        if (built == null) {
          _dropUnsorted(name);
          continue;
        }
        _unsorted[name] = built;
        rebuiltMembers.add(name);
        activeNames.add(name);
        continue;
      }
      activeNames.add(name);
    }

    if (_unsorted.length != activeNames.length) {
      _unsorted.removeWhere((name, _) => !activeNames.contains(name));
    }
  }

  Map<String, Group> _sortGroups(
    _BuildRequest request,
    List<String> orderedNames,
    Set<String> rebuiltMembers,
  ) {
    final result = <String, Group>{};
    switch (request.sortType) {
      case ProxiesSortType.none:
        for (final name in orderedNames) {
          if (_lastSortType != ProxiesSortType.none ||
              !_sent.containsKey(name) ||
              rebuiltMembers.contains(name)) {
            result[name] = _unsorted[name]!;
          }
        }
      case ProxiesSortType.name:
        final toSort = <Group>[
          for (final name in orderedNames)
            if (_lastSortType != ProxiesSortType.name ||
                !_sent.containsKey(name) ||
                rebuiltMembers.contains(name))
              _unsorted[name]!,
        ];
        if (toSort.isNotEmpty) {
          final sorted = computeSort(
            groups: toSort,
            sortType: ProxiesSortType.name,
            delayMap: const {},
            selectedMap: const {},
            defaultTestUrl: '',
          );
          for (final group in sorted) {
            result[group.name] = group;
          }
        }
      case ProxiesSortType.delay:
        final allUnsorted = [for (final name in orderedNames) _unsorted[name]!];
        final sorted = computeSort(
          groups: allUnsorted,
          sortType: ProxiesSortType.delay,
          delayMap: request.delayMap,
          selectedMap: request.selectedMap,
          defaultTestUrl: request.defaultTestUrl,
        );
        for (final group in sorted) {
          result[group.name] = group;
        }
    }
    return result;
  }

  void _dropUnsorted(String name) {
    _unsorted.remove(name);
  }
}

bool _sameProxyIdentities(List<Proxy> a, List<Proxy> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (!identical(a[i], b[i])) {
      return false;
    }
  }
  return true;
}
