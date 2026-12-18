part of 'singbox_core_api.dart';

final class _ProxiesListing extends ProxiesReset {
  @override
  final ProxyGroupsDto groups;

  const _ProxiesListing(this.groups);
}

extension _ProxyListing on SingBoxCoreApi {
  /// sing-box restores picks and mode from the cache file every profile
  /// shares, so the app's own are put back.
  Future<void> _settle(_Running running) async {
    try {
      final proxies = await running.clash.proxies();
      final picked = selectionsOf(proxies);
      var moved = false;
      for (final MapEntry(key: group, value: proxy) in _selection.entries) {
        final listed = proxies[group];
        if (listed == null ||
            listed['type'] != 'Selector' ||
            picked[group] == proxy ||
            !(listed['all'] as List? ?? const []).contains(proxy)) {
          continue;
        }
        await running.clash.select(group, proxy);
        picked[group] = proxy;
        moved = true;
      }
      if (_mode case final mode?) {
        final target = clashModeOf(mode, running.config.clashModes);
        if (target != null &&
            (await running.clash.configs())['mode'] != target) {
          await running.clash.setMode(target);
          moved = true;
        }
      }
      if (!identical(running, _running)) return;
      _picked = picked;
      if (moved) _moveRoute();
    } on Object {
      return;
    }
  }

  /// One `GET /proxies` feeds every watcher, read each [proxyPollInterval].
  void _watch() {
    if (_watchers++ == 0) {
      _poll = Timer.periodic(proxyPollInterval, (_) => _changed());
    }
  }

  void _unwatch() {
    if (--_watchers > 0) return;
    _poll?.cancel();
    _poll = null;
  }

  void _changed() {
    if (_watchers > 0) unawaited(_refresh());
  }

  /// A test settling triggers it; a whole group settles as one read.
  void _changedSoon() {
    _soon ??= Timer(const Duration(milliseconds: 300), () {
      _soon = null;
      _changed();
    });
  }

  Future<void> _refresh() {
    if (_reading case final reading?) {
      _readAgain = true;
      return reading;
    }
    return _reading = _read().whenComplete(() {
      _reading = null;
      if (_readAgain) {
        _readAgain = false;
        _changed();
      }
    });
  }

  Future<void> _read() async {
    final running = _running;
    if (running == null) return _readStaged();
    try {
      await _settled;
      final proxies = await running.clash.proxies();
      if (!identical(running, _running) || _listings.isClosed) return;
      _picked = selectionsOf(proxies);
      _noteRoute(routeKeyOf(proxies));
      _noteDelays(running, proxies);
      _listings.add(
        proxyGroupsOf(
          proxies,
          testUrls: running.testUrls,
          icons: running.groupIcons,
        ),
      );
    } on CoreMethodException catch (error) {
      if (!_listings.isClosed) _listings.addError(error);
    }
  }

  Future<void> _readStaged() async {
    final staged = _staged;
    final outbounds = await (_stagedOutbounds ?? _outboundsOfStaged());
    if (_running != null || !identical(staged, _staged)) return;
    if (_listings.isClosed) return;
    _listings.add(
      outbounds == null
          ? const ProxyGroupsDto()
          : configProxyGroupsOf(
              outbounds,
              selection: _selection,
              icons: staged?.groupIcons ?? const {},
            ),
    );
  }

  Future<Map<String, JsonMap>>? _outboundsOfStaged() {
    final json = _staged?.json;
    if (json == null) return null;
    return _stagedOutbounds = _outboundsOffUi(json);
  }

  /// A pick made while stopped is kept for [_settle] to make on the next run.
  Future<SelectResult> _selectStaged(String group, String proxy) async {
    final outbounds = await (_stagedOutbounds ?? _outboundsOfStaged());
    final members = outbounds?[group]?['outbounds'];
    if (outbounds?[group]?['type'] != 'selector' ||
        members is! List ||
        !members.contains(proxy)) {
      throw _notRunning;
    }
    _selection = {..._selection, group: proxy};
    _changed();
    return (changed: false, seq: _seq);
  }

  void _noteRoute(String key) {
    final last = _routeKey;
    _routeKey = key;
    if (last != null && last != key) {
      _routeVersion++;
      _routeMoved.add(null);
    }
  }

  /// sing-box keeps each node's last delay whatever URL measured it.
  void _noteDelays(_Running running, Map<String, JsonMap> proxies) {
    final events = <CoreEventDto>[];
    for (final MapEntry(key: group, value: url) in running.testUrls.entries) {
      for (final member in proxies[group]?['all'] as List? ?? const []) {
        final key = '$url\u0000$member';
        if (proxies['$member']?['history'] case [
          {'time': final String time, 'delay': final int delay},
          ...,
        ] when delay > 0 && _delayTimes[key] != time) {
          _delayTimes[key] = time;
          events.add(
            DelayEvent(DelayResult(name: '$member', url: url, value: delay)),
          );
        }
      }
    }
    if (events.isNotEmpty && !_delays.isClosed) _delays.add(events);
  }

  /// Android's mixed inbound for a config without one, 7890 if out of range.
  int? _serviceMixedPort(_Running running) {
    final port = running.proxyInbound ? null : serviceProxyPort?.call();
    if (port == null) return null;
    return isUsableMixedPort(port) ? port : defaultMixedPort;
  }
}

Map<String, JsonMap> _outboundsOfJson(String json) =>
    outboundsOf(decodeSingBoxConfig(json));

Future<Map<String, JsonMap>> _outboundsOffUi(String json) =>
    json.length < singBoxOffloadChars
    ? Future.value(_outboundsOfJson(json))
    : Isolate.run(() => _outboundsOfJson(json));

String _listingKey(ProxyGroupsDto groups) => [
  for (final group in groups.groups)
    [
      group.name,
      group.type,
      '${group.now}',
      group.icon,
      ...?group.all,
    ].join('\u0001'),
  for (final node in groups.nodes) '${node.name}\u0001${node.type}',
].join('\u0000');
