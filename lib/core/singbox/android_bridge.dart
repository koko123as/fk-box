import 'package:flutter/services.dart';
import 'package:mew_box/common/exception.dart';

const singBoxChannelName = 'com.season.box/singbox';

final class SingBoxStatus {
  /// False in a build without the libbox module.
  final bool available;

  /// The next VPN run uses sing-box instead of Concord.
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

final class SingBoxAndroidBridge {
  final MethodChannel _channel;

  const SingBoxAndroidBridge({
    MethodChannel channel = const MethodChannel(singBoxChannelName),
  }) : _channel = channel;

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
