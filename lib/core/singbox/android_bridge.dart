import 'package:flutter/services.dart';
import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/print.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/enum/enum.dart';

import 'tailscale.dart';

const singBoxChannelName = 'com.season.box/singbox';
const singBoxTailscaleChannelName = 'com.season.box/singbox/tailscale';

final class SingBoxStatus {
  /// False in a build without the libbox module.
  final bool available;

  final bool selected;
  final bool running;

  const SingBoxStatus({
    required this.available,
    required this.selected,
    required this.running,
  });

  factory SingBoxStatus.fromMap(Map<Object?, Object?> map) {
    return SingBoxStatus(
      available: map['available'] == true,
      selected: map['selected'] == true,
      running: map['running'] == true,
    );
  }
}

/// sing-box's warnings and errors the service sends with `log`, as the app log
/// takes them: sing-box counts its levels from panic (0) to trace (6).
List<(LogLevel, String)> singBoxLogLines(Object? arguments) => [
  if (arguments is List)
    for (final line in arguments)
      if (line case {'level': final int level, 'message': final String text})
        (level <= 2 ? LogLevel.error : LogLevel.warning, 'sing-box: $text'),
];

/// The host names its own failures by code; sing-box's come as its message.
String _messageOf(PlatformException error) {
  final l10n = currentAppLocalizations;
  return switch (error.code) {
    'not_running' => l10n.memoryCoreNotRunning,
    'config_empty' => l10n.emptyTip(l10n.profile),
    'unavailable' => l10n.singBoxMissingTip,
    'tailscale_ping_timeout' => l10n.tailscalePingTimeoutTip,
    'tailscale_ping_failed' => l10n.tailscalePingFailedTip,
    _ => error.message ?? error.code,
  };
}

final class SingBoxAndroidBridge implements SingBoxTailnetHost {
  final MethodChannel _channel;
  final EventChannel _tailscale;

  const SingBoxAndroidBridge({
    MethodChannel channel = const MethodChannel(singBoxChannelName),
    EventChannel tailscale = const EventChannel(singBoxTailscaleChannelName),
  }) : _channel = channel,
       _tailscale = tailscale;

  @override
  Stream<List<MeshStatus>> watch() => _tailscale
      .receiveBroadcastStream()
      .map(meshStatusesOf)
      .handleError(
        (Object error) => throw MessageException(
          error is PlatformException ? _messageOf(error) : '$error',
        ),
      );

  @override
  Future<void> setExitNode(String endpoint, String peer) =>
      _invoke('tailscaleExitNode', {'endpoint': endpoint, 'peer': peer});

  @override
  Future<void> logout(String endpoint) =>
      _invoke('tailscaleLogout', {'endpoint': endpoint});

  @override
  Future<MeshPingResult> ping(
    String endpoint,
    String address,
    Duration timeout,
  ) async {
    final result = await _invoke('tailscalePing', {
      'endpoint': endpoint,
      'address': address,
      'timeoutMs': timeout.inMilliseconds,
    });
    return meshPingOf(result is Map ? result : const {});
  }

  Future<Object?> _invoke(String method, Map<String, Object> arguments) async {
    try {
      return await _channel.invokeMethod<Object?>(method, arguments);
    } on PlatformException catch (error) {
      throw MessageException(_messageOf(error));
    }
  }

  /// Null when libbox accepts [config], otherwise why it does not.
  Future<String?> checkConfig(String config) {
    return _channel.invokeMethod<String>('checkConfig', config);
  }

  Future<SingBoxStatus> start(String config) => _call('start', config);

  Future<SingBoxStatus> reload(String config) => _call('reload', config);

  Future<SingBoxStatus> stop() => _call('stop');

  Future<SingBoxStatus> status() => _call('status');

  /// What the VPN service's sing-box runs, null while none runs.
  Future<String?> runningConfig() =>
      _channel.invokeMethod<String>('runningConfig');

  /// Hands [onStatus] the status each time the VPN service starts or stops
  /// sing-box. A later listener replaces this one; null removes it.
  void listen(void Function(SingBoxStatus status)? onStatus) {
    if (onStatus == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      final arguments = call.arguments;
      if (call.method == 'status' && arguments is Map<Object?, Object?>) {
        onStatus(SingBoxStatus.fromMap(arguments));
      } else if (call.method == 'log') {
        for (final (level, text) in singBoxLogLines(arguments)) {
          commonPrint.log(text, logLevel: level);
        }
      }
    });
  }

  Future<SingBoxStatus> _call(String method, [String? config]) async {
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>(
        method,
        config,
      );
      return SingBoxStatus.fromMap(result ?? const {});
    } on PlatformException catch (error) {
      throw MessageException(_messageOf(error));
    }
  }
}
