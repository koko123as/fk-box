import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mew_box/common/common.dart';

/// The keys of Android's `SfaSettings`, which the VPN service reads itself.
abstract final class SfaSettingKey {
  static const allowBypass = 'allow_bypass';
  static const dynamicNotification = 'dynamic_notification';
  static const perAppManagedMode = 'per_app_managed_mode';
  static const oomKillerEnabled = 'oom_killer_enabled';
  static const oomKillerDisabled = 'oom_killer_disabled';
  static const oomMemoryLimitMb = 'oom_memory_limit_mb';

  /// B-box's `autoRestart` toggles: a running VPN reruns to take them.
  static const autoRestart = {allowBypass, dynamicNotification};
}

/// The bounds B-box's `BoxSettings` puts on the memory limit, in MiB.
const sfaOomMemoryLimitMin = 10;
const sfaOomMemoryLimitMax = 4096;

const sfaOomMemoryLimitDefault = 50;

@immutable
class SfaSettings {
  final bool allowBypass;
  final bool dynamicNotification;
  final bool perAppManagedMode;
  final int perAppManagedCount;
  final bool oomKillerEnabled;
  final bool oomKillerDisabled;
  final int oomMemoryLimitMb;
  final bool pinShortcutSupported;

  /// Null while sing-box is not running; otherwise whether the profile's tun
  /// sets an HTTP proxy Android can take, and whether it does.
  final ({bool available, bool enabled})? systemProxy;

  const SfaSettings({
    this.allowBypass = false,
    this.dynamicNotification = true,
    this.perAppManagedMode = false,
    this.perAppManagedCount = 0,
    this.oomKillerEnabled = false,
    this.oomKillerDisabled = true,
    this.oomMemoryLimitMb = sfaOomMemoryLimitDefault,
    this.pinShortcutSupported = false,
    this.systemProxy,
  });

  bool get running => systemProxy != null;

  factory SfaSettings.fromMap(Map<Object?, Object?> map) {
    bool flag(String key, bool fallback) => map[key] as bool? ?? fallback;
    int number(String key, int fallback) =>
        (map[key] as num?)?.toInt() ?? fallback;
    final proxy = map['system_proxy'] as Map<Object?, Object?>?;
    final systemProxy = proxy == null ? null : _proxyStatus(proxy);
    return SfaSettings(
      allowBypass: flag(SfaSettingKey.allowBypass, false),
      dynamicNotification: flag(SfaSettingKey.dynamicNotification, true),
      perAppManagedMode: flag(SfaSettingKey.perAppManagedMode, false),
      perAppManagedCount: number('per_app_managed_count', 0),
      oomKillerEnabled: flag(SfaSettingKey.oomKillerEnabled, false),
      oomKillerDisabled: flag(SfaSettingKey.oomKillerDisabled, true),
      oomMemoryLimitMb: number(
        SfaSettingKey.oomMemoryLimitMb,
        sfaOomMemoryLimitDefault,
      ),
      pinShortcutSupported: flag('pin_shortcut_supported', false),
      systemProxy: systemProxy,
    );
  }

  static ({bool available, bool enabled}) _proxyStatus(
    Map<Object?, Object?> map,
  ) {
    return (
      available: map['available'] as bool? ?? false,
      enabled: map['enabled'] as bool? ?? false,
    );
  }
}

/// Android's `SfaSettingsPlugin`. Each change answers with every setting as
/// stored, once a running sing-box has taken it.
class SfaSettingsHost {
  final MethodChannel _channel;

  const SfaSettingsHost([
    this._channel = const MethodChannel('$packageName/sfa_settings'),
  ]);

  Future<SfaSettings> getAll() => _read('getAll');

  Future<SfaSettings> set(String key, Object value) {
    return _read('set', {'key': key, 'value': value});
  }

  /// B-box's dashboard `systemProxy.set`: sing-box reruns with Android's
  /// HTTP proxy on or off.
  Future<SfaSettings> setSystemProxyEnabled(bool enabled) {
    return _read('setSystemProxyEnabled', enabled);
  }

  /// False when the launcher pins no shortcuts.
  Future<bool> requestPinShortcut() async {
    return await _channel.invokeMethod<bool>('requestPinShortcut') ?? false;
  }

  Future<SfaSettings> _read(String method, [Object? arguments]) async {
    final map = await _channel.invokeMapMethod<Object?, Object?>(
      method,
      arguments,
    );
    return SfaSettings.fromMap(map ?? const {});
  }
}

final sfaSettingsHost = system.isAndroid ? const SfaSettingsHost() : null;
