import 'dart:async';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/config.dart';
import 'package:mew_box/providers/core.dart';
import 'package:mew_box/providers/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

class CoreManager extends ConsumerStatefulWidget {
  final Widget child;

  const CoreManager({super.key, required this.child});

  @override
  ConsumerState<CoreManager> createState() => _CoreContainerState();
}

class _CoreContainerState extends ConsumerState<CoreManager> {
  CoreController get _core => ref.read(coreHandlerProvider);

  late final CounterDemand _demand = ref.read(connectionBookProvider).demand;

  final _feeds = <String, StreamSubscription<Object?>>{};
  StreamSubscription<String>? _crashes;
  ProviderSubscription<ConfigPatch>? _edits;
  bool _away = false;
  var _shownSince = 0;
  bool _usageOn = false;
  bool _metering = false;
  Timer? _usageTimer;

  static const _pausedAway = ['connections', 'counters', 'logs'];

  @override
  void initState() {
    super.initState();
    _demand.addListener(_syncConnectionCounters);
    _crashes = _core.crashes.listen(_onCrash);
    ref.read(updatingActionProvider.notifier);
    // A rejected profile stays selected on purpose: silently reverting to
    // the previous one hides the error and looks like the switch was lost.
    ref.listenManual(currentProfileIdProvider, (prev, next) {
      if (prev == next) return;
      runAfterFrame(() {
        unawaited(ref.read(setupActionProvider.notifier).fullSetup());
      });
    });
    _watchEdits();
    ref.listenManual(setupPatchProvider, (prev, next) {
      if (prev != next) {
        ref
            .read(setupActionProvider.notifier)
            .applyProfileDebounce(silence: true);
      }
    });
    ref.listenManual(appSettingProvider.select((state) => state.openLogs), (
      prev,
      next,
    ) {
      if (prev != next) {
        _syncLogFeed();
      }
    });
    ref.listenManual(appVisibleProvider, (_, visible) {
      _setAway(!visible);
      if (visible && _usageOn) {
        _collectUsage();
      }
      _syncUsage();
    }, fireImmediately: true);
    ref.listenManual(
      appSettingProvider.select((state) => state.trafficStatistics),
      (_, enabled) {
        _syncUsage();
        if (!enabled) {
          unawaited(ref.read(usageActionProvider.notifier).end());
        }
      },
    );
    ref.listenManual(coreStatusProvider, (prev, next) {
      if (next == CoreStatus.connected && prev != CoreStatus.connected) {
        _openFeeds();
        if (!ref.read(appSettingProvider).trafficStatistics) {
          unawaited(ref.read(usageActionProvider.notifier).stop());
        }
      } else if (next != CoreStatus.connected) {
        _closeFeeds();
        ref.read(proxiesActionProvider.notifier).closeGroupsFeed();
      }
      if (prev == CoreStatus.connected && next != CoreStatus.connected) {
        ref.read(connectionBookProvider).clear();
        ref.read(requestsProvider.notifier).closeAll();
      }
      _syncUsage();
    }, fireImmediately: true);
  }

  /// Samples sing-box every [usageSampleInterval] on every platform.
  void _syncUsage() {
    final android = !ref.read(separateCoreProvider);
    final metering =
        ref.read(coreStatusProvider) == CoreStatus.connected &&
        ref.read(appSettingProvider).trafficStatistics;
    final on = metering && (!android || ref.read(appVisibleProvider));
    if (metering != _metering) {
      _metering = metering;
      _usageTimer?.cancel();
      _usageTimer = metering
          ? Timer.periodic(usageSampleInterval, (_) => _sampleUsage(android))
          : null;
      if (metering && android) _sampleUsage(android);
    }
    if (on == _usageOn) {
      return;
    }
    _usageOn = on;
    if (on) {
      _collectUsage();
    }
  }

  void _sampleUsage(bool android) {
    final usage = ref.read(usageActionProvider.notifier);
    unawaited(android ? usage.sample() : usage.collect());
  }

  void _collectUsage() {
    unawaited(ref.read(usageActionProvider.notifier).collect());
  }

  void _feed<T>(String name, Stream<T> stream, void Function(T value) onData) {
    unawaited(_feeds.remove(name)?.cancel());
    _feeds[name] = stream.listen(
      (value) {
        if (mounted) {
          onData(value);
        }
      },
      onError: (Object error) => commonPrint.log(
        '$name feed: ${compactError(error)}',
        logLevel: coreFailureLogLevel(error),
      ),
    );
    if (_away && _pausedAway.contains(name)) {
      _feeds[name]!.pause();
    }
  }

  void _openFeeds() {
    _closeFeeds();
    final api = _core.api;
    ref.read(connectionBookProvider).clear();
    ref.read(requestsProvider.notifier).startOver();
    _sync
      ..reset()
      ..onApplied = _resyncState;
    _feed('events', api.watchEvents(delays: true, state: true), _onEvents);
    unawaited(_resyncState());
    _feed('engine', api.watchEngineStatus(), _onEngineStatus);
    _openConnections();
    if (!_away || trayPort?.listsGroups == true) {
      ref.read(proxiesActionProvider.notifier).openGroupsFeed();
    }
    _syncLogFeed();
  }

  /// Kept for the session: a new watch's snapshot misses what closed meanwhile.
  void _openConnections() {
    _feed(
      'connections',
      _core.api.watchConnections(maxBatchMs: 250, counters: false),
      _onConnections,
    );
    _syncConnectionCounters();
  }

  void _syncConnectionCounters() {
    if (!_feeds.containsKey('connections') ||
        _demand.wanted == _feeds.containsKey('counters')) {
      return;
    }
    if (!_demand.wanted) {
      unawaited(_feeds.remove('counters')?.cancel());
      return;
    }
    _feed(
      'counters',
      _core.api.watchConnections(maxBatchMs: 250, counters: true),
      _onCounters,
    );
  }

  void _setAway(bool away) {
    if (away == _away) {
      return;
    }
    _away = away;
    if (!away) {
      _shownSince = DateTime.now().millisecondsSinceEpoch;
    }
    for (final name in _pausedAway) {
      if (away) {
        _feeds[name]?.pause();
      } else {
        _feeds[name]?.resume();
      }
    }
    _syncGroupsFeed();
  }

  /// sing-box is polled for its groups, so nobody looking stops the polls,
  /// unless the macOS menu bar lists them; a feed opened again lists them
  /// whole.
  void _syncGroupsFeed() {
    if (ref.read(coreStatusProvider) != CoreStatus.connected) return;
    final proxies = ref.read(proxiesActionProvider.notifier);
    if (_away && trayPort?.listsGroups != true) {
      proxies.closeGroupsFeed();
    } else {
      proxies.openGroupsFeed();
    }
  }

  void _closeFeeds() {
    for (final feed in _feeds.values) {
      unawaited(feed.cancel());
    }
    _feeds.clear();
  }

  void _syncLogFeed() {
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      return;
    }
    if (ref.read(appSettingProvider).openLogs) {
      _feed('logs', _core.api.watchLogs(), _onLogs);
    } else {
      unawaited(_feeds.remove('logs')?.cancel());
    }
  }

  @override
  void dispose() {
    _demand.removeListener(_syncConnectionCounters);
    unawaited(_crashes?.cancel());
    _closeFeeds();
    _usageTimer?.cancel();
    super.dispose();
  }

  void _onEvents(List<CoreEventDto> events) {
    List<Delay>? delays;
    for (final (index, event) in events.indexed) {
      switch (event) {
        case DelayEvent(:final result):
          (delays ??= []).add(delayOf(result));
          if (index + 1 == events.length || events[index + 1] is! DelayEvent) {
            ref.read(proxiesActionProvider.notifier).setDelays(delays);
            delays = null;
          }
        case final StateChangedEvent event:
          _writeState(_sync.take(event));
        case EventsResynced():
          unawaited(_resyncState());
        case UnknownCoreEvent():
          break;
      }
    }
  }

  CoreStateSync get _sync => ref.read(coreStateSyncProvider);

  Future<void> _resyncState() async {
    if (!mounted) {
      return;
    }
    final generation = _sync.resync();
    if (generation == null) {
      return;
    }
    final mark = await preferences.getAppliedConfigMark();
    if (!mounted) {
      return;
    }
    try {
      final state = await _core.api.general();
      if (mounted) {
        _writeState(
          _sync.settle(generation, state, fellBack: mark.isEmptyFallback),
        );
      }
    } catch (error) {
      if (error is CoreMethodException && error.code == 'conflict') {
        // No config applied yet; the baseline after the first apply follows.
        return;
      }
      commonPrint.log(
        'config.general: ${compactError(error)}',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }

  void _watchEdits() {
    _edits = ref.listenManual(updateParamsProvider, (prev, next) {
      if (prev != next) {
        ref.read(setupActionProvider.notifier).updateConfigDebounce();
      }
    });
  }

  void _hearPendingEdits() => ref.read(updateParamsProvider);

  void _adoptWithoutSendingBack(GeneralSettings general) {
    _hearPendingEdits();
    _edits?.close();
    ref.read(coreGeneralActionProvider.notifier).adopt(general);
    _watchEdits();
  }

  void _writeState(List<StateWrite> writes) {
    for (final write in writes) {
      switch (write) {
        case SelectionWrite(:final group, :final proxy):
          final profileId =
              _sync.profileId ?? ref.read(currentProfileIdProvider);
          if (profileId != null) {
            ref
                .read(profilesActionProvider.notifier)
                .setSelection(profileId, group, proxy);
          }
        case GeneralWrite(:final general):
          _adoptWithoutSendingBack(general);
      }
    }
  }

  void _onConnections(ConnectionUpdate update) {
    final change = ref.read(connectionBookProvider).apply(update);
    ref.read(requestsProvider.notifier).update((log) {
      final next = log.open(change.opened).updateTraffic(change.counters);
      return change.closed.isEmpty
          ? next
          : next.close(change.closed, DateTime.now(), ends: change.ended);
    });
    if (change.opened.isNotEmpty) {
      ref
          .read(requestCountProvider.notifier)
          .update((count) => count + change.opened.length);
    }
  }

  void _onCounters(ConnectionUpdate update) {
    final counters = ref.read(connectionBookProvider).countersOf(update);
    if (counters.isNotEmpty) {
      ref.read(requestsProvider.notifier).updateTraffic(counters);
    }
  }

  void _onLogs(List<LogEntry> entries) {
    if (entries.isEmpty) return;
    final logs = entries.map(logOf).toList(growable: false);
    ref.read(logsProvider.notifier).update((state) => state.appendAll(logs));
    for (final (index, log) in logs.indexed) {
      if (log.logLevel == LogLevel.error &&
          entries[index].time >= _shownSince) {
        throttler.call(
          FunctionTag.coreErrorNotifier,
          () => dialogs.showBanner(log.payload, level: BannerLevel.error),
          duration: const Duration(seconds: 3),
          fire: true,
        );
        break;
      }
    }
  }

  void _onEngineStatus(EngineStatus status) {
    ref.read(serviceFaultsProvider.notifier).value = status.faults;
    final tunFault = status.faults
        .where((fault) => fault.service == FaultService.tun)
        .firstOrNull;
    if (tunFault == null ||
        system.isAndroid ||
        !ref.read(patchClashConfigProvider).tun.enable) {
      return;
    }
    ref
        .read(setupActionProvider.notifier)
        .disableTunThisRun(
          '${currentAppLocalizations.tunStartFailed}\n${tunFault.reasonLabel}',
        );
  }

  void _onCrash(String message) {
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      return;
    }
    ref.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
    ref.read(coreStopReasonProvider.notifier).value = message;
    ref.read(setupActionProvider.notifier).onCoreLost();
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      dialogs.showBanner(message, level: BannerLevel.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
