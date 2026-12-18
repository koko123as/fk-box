import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/backend.dart';
import 'package:mew_box/core/desktop/model.dart';
import 'package:mew_box/core/error_message.dart';
import 'package:mew_box/plugins/service.dart' show Service;

import 'clash_api.dart';
import 'config.dart';
import 'engine.dart';
import 'group_icons.dart';
import 'singbox_core_api.dart';

typedef SingBoxReadyCheck = Future<void> Function(SingBoxConfig config);

const _closedError = 'Core lifecycle is closed';
const _attachAttempts = 3;

/// A stop waits this long at most for the usage sing-box still holds.
const _keepUsage = Duration(seconds: 1);

/// Waits until the Clash API [config] injected answers, which is when
/// sing-box has finished starting.
Future<void> waitForSingBoxClashApi(
  SingBoxConfig config, {
  Duration timeout = const Duration(seconds: 10),
  Duration interval = const Duration(milliseconds: 100),
}) async {
  final clash = SingBoxClashApi(
    controller: config.clashApiController,
    secret: config.clashApiSecret,
  );
  final waited = Stopwatch()..start();
  try {
    while (true) {
      try {
        await clash.version();
        return;
      } on Exception {
        if (waited.elapsed >= timeout) {
          throw MessageException(currentAppLocalizations.coreStartTimeoutTip);
        }
        await Future<void>.delayed(interval);
      }
    }
  } finally {
    clash.close();
  }
}

/// The Core lifecycle: sing-box runs through [SingBoxEngine] once a profile is
/// applied, and [api] reaches its Clash API while it runs.
final class SingBoxBackend extends CoreBackend implements SingBoxEngineHost {
  @override
  final SingBoxCoreApi api;

  @override
  final Service? androidService;

  final SingBoxEngine _engine;
  final Future<String> Function() _runConfigPath;
  final Future<SingBoxInjection> Function() _injection;
  final Future<void> Function()? _prepare;
  final SingBoxReadyCheck _ready;
  final Duration _attachBackoff;
  final _crashes = StreamController<String>.broadcast();
  final _modes = StreamController<List<String>>.broadcast();
  Future<void> _last = Future<void>.value();
  Future<CoreLifecycleResult>? _closing;
  int _revision = 0;
  bool _started = false;
  bool _listening = false;
  SingBoxInjection? _injected;
  String? _profileText;
  SingBoxConfig? _config;

  SingBoxBackend({
    required SingBoxEngine engine,
    required this.api,
    required Future<String> Function() runConfigPath,
    required Future<SingBoxInjection> Function() injection,
    Future<void> Function()? prepare,
    SingBoxReadyCheck? ready,
    Duration attachBackoff = const Duration(seconds: 1),
    this.androidService,
  }) : _engine = engine,
       _attachBackoff = attachBackoff,
       _runConfigPath = runConfigPath,
       _injection = injection,
       _prepare = prepare,
       _ready = ready ?? waitForSingBoxClashApi {
    api.host = this;
  }

  @override
  Stream<String> get crashes => _crashes.stream;

  @override
  int get lifecycleRevision => _revision;

  /// The config sing-box runs, or runs once the app listens.
  SingBoxConfig? get config => _config;

  /// The `clash_mode` values the applied profile's rules match, which are the
  /// modes the app can switch between; none with no profile.
  List<String> get clashModes => _config?.clashModes ?? const [];

  /// The applied profile's tailscale endpoint tags; they change as
  /// [clashModesChanged] fires.
  List<String> get tailscaleEndpoints =>
      _config?.tailscaleEndpoints ?? const [];

  /// Fires with [clashModes] each time a profile is applied or dropped.
  Stream<List<String>> get clashModesChanged => _modes.stream;

  bool get _closed => _closing != null;

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _last.then((_) => operation());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  CoreLifecycleResult _result(int revision, CoreLifecycleOutcome outcome) =>
      CoreLifecycleResult(revision: revision, outcome: outcome);

  @override
  Future<CoreLifecycleResult> start() {
    if (_closed) return Future.error(StateError(_closedError));
    final revision = ++_revision;
    return _serial(() => _start(revision));
  }

  Future<CoreLifecycleResult> _start(int revision) async {
    if (_started) {
      return _result(revision, CoreLifecycleOutcome.coalesced);
    }
    await _prepare?.call();
    _engine.onRunning = _onRunning;
    _started = true;
    if (_config == null && _engine.followsVpnService) await _adoptRunning();
    return _result(revision, CoreLifecycleOutcome.applied);
  }

  /// The VPN service keeps sing-box running past the app's session, on the
  /// Clash API the session that started it injected; a session that skips
  /// pushing an unchanged profile reaches that run only through the config
  /// the service hands back.
  Future<void> _adoptRunning() async {
    final running = await _serviceRun();
    if (running == null || _config != null) return;
    await _adopt(running);
    _attachLater(0);
  }

  Future<SingBoxConfig?> _serviceRun() async {
    final text = await _engine.runningConfig();
    if (text == null || text.trim().isEmpty) return null;
    return runningSingBoxConfigOffUi(text);
  }

  Future<SingBoxConfig> _adopt(SingBoxConfig running) async {
    final current = _config;
    if (current != null && current.json == running.json) return current;
    _injected = (await _injection()).withClashApiOf(running);
    _setConfig(running);
    return running;
  }

  /// Reaches the run the service holds, which a tile, boot or always-on VPN
  /// may have started on another session's Clash API.
  void _attachLater(int attempt) {
    final revision = _revision;
    final attach = _serial(() async {
      if (revision != _revision || !_started || api.isAttached) return;
      final running = _engine.followsVpnService ? await _serviceRun() : null;
      final config = running == null ? _config : await _adopt(running);
      if (config == null) return;
      try {
        await _attachWhenReady(config);
      } catch (_) {
        if (running == null || attempt + 1 >= _attachAttempts) rethrow;
        unawaited(
          Future<void>.delayed(
            _attachBackoff * (attempt + 1),
            () => _attachLater(attempt + 1),
          ),
        );
      }
    });
    unawaited(attach.catchError((Object _) {}));
  }

  /// As SFA's command client reconnects each time its screen comes back,
  /// the burst of tries [_attachLater] gives up after starts over here.
  @override
  void reattach() {
    if (_closed || !_started || api.isAttached) return;
    if (_engine.followsVpnService) _attachLater(0);
  }

  /// On Android sing-box keeps running with the VPN service, and the apply
  /// that follows reloads it; on desktop the process stops.
  @override
  Future<CoreLifecycleResult> restart() {
    if (_closed) return Future.error(StateError(_closedError));
    final revision = ++_revision;
    return _serial(() async {
      if (_engine.followsVpnService) {
        api.detach();
      } else {
        await _halt();
      }
      _started = false;
      return _start(revision);
    });
  }

  @override
  Future<CoreLifecycleResult> close() => _closing ??= _close();

  Future<CoreLifecycleResult> _close() async {
    final revision = ++_revision;
    try {
      return await _serial(() async {
        await _halt();
        _engine.onRunning = null;
        if (identical(api.host, this)) api.host = null;
        _started = false;
        return _result(revision, CoreLifecycleOutcome.applied);
      });
    } finally {
      await _crashes.close();
      await _modes.close();
    }
  }

  @override
  Future<void> startEngine() => _serial(() async {
    _listening = true;
    final config = _config;
    if (config != null) await _run(config);
  });

  @override
  Future<void> stopEngine() => _serial(() async {
    _listening = false;
    await _halt();
  });

  /// An empty profile leaves nothing to run, so sing-box stops.
  @override
  Future<void> applyProfile(String? profilePath) => _serial(() async {
    final text = await _readText(profilePath ?? await _runConfigPath());
    if (text.trim().isEmpty) {
      _profileText = null;
      _setConfig(null);
      await _halt();
      return;
    }
    final injection = _injected ??= await _injection();
    final config = await buildSingBoxConfigOffUi(
      profile: text,
      injection: injection,
    );
    _profileText = text;
    await _apply(config);
  });

  @override
  Future<void> reinject() => _serial(() async {
    final text = _profileText;
    final injection = _injected;
    if (text == null || injection == null) return;
    final config = await buildSingBoxConfigOffUi(
      profile: text,
      injection: injection,
    );
    final current = _config;
    if (current != null &&
        config.json == current.withSecret(config.clashApiSecret).json) {
      return;
    }
    await _apply(config);
  });

  /// A fresh secret keeps the instance a SIGHUP replaces from passing for it.
  Future<void> _apply(SingBoxConfig config) async {
    if (_engine.followsVpnService) {
      _setConfig(config);
      return _run(config);
    }
    final keyed = _listening ? config.withSecret(newClashApiSecret()) : config;
    _setConfig(keyed);
    if (_listening) await _run(keyed);
  }

  @override
  Future<List<IssueInfo>> validateProfile(String profilePath) async {
    try {
      final text = await _readText(profilePath);
      final config = parseSingBoxProfile(text);
      takeSingBoxGroupIcons(config);
      if (await _engine.check(jsonEncode(config)) case final issue?) {
        throw ProfileConfigException(ProfileConfigError.checkFailed, issue);
      }
      return const [];
    } on ProfileConfigException catch (error) {
      return [
        IssueInfo(
          message: userFacingErrorMessage(error, currentAppLocalizations),
        ),
      ];
    }
  }

  void _setConfig(SingBoxConfig? config) {
    _config = config;
    api.stage(config);
    if (!_modes.isClosed) _modes.add(clashModes);
  }

  Future<void> _run(SingBoxConfig config) async {
    if (await _engine.run(config.json)) {
      await _attachWhenReady(config);
    } else {
      api.detach();
    }
  }

  Future<void> _attachWhenReady(SingBoxConfig config) async {
    try {
      await _ready(config);
    } catch (_) {
      api.detach();
      if (!_engine.followsVpnService) await _engine.stop();
      rethrow;
    }
    if (identical(_config, config)) api.attach(config);
  }

  Future<void> _halt() async {
    await api.keepUsage().timeout(_keepUsage).catchError((Object _) {});
    api.detach();
    await _engine.stop();
  }

  void _onRunning(bool running, String? reason) {
    if (!running) {
      api.detach();
      if (reason != null && !_crashes.isClosed) _crashes.add(reason);
      return;
    }
    if (!api.isAttached && !_closed) _attachLater(0);
  }
}

Future<String> _readText(String path) async {
  final file = File(path);
  if (!await file.exists()) return '';
  try {
    return utf8.decode(await file.readAsBytes());
  } on FormatException {
    throw const ProfileConfigException(ProfileConfigError.notUtf8);
  }
}
