import 'package:flutter/services.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/api/dto.dart';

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
          error is PlatformException ? error.message ?? error.code : '$error',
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
      throw MessageException(error.message ?? error.code);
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
      throw MessageException(error.message ?? error.code);
    }
  }
}
