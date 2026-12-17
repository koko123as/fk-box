import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated/clash_config.freezed.dart';

part 'generated/clash_config.g.dart';

const defaultClashConfig = PatchClashConfig();

const defaultTun = Tun();
const defaultMixedPort = 7890;

@freezed
abstract class Proxy with _$Proxy {
  const factory Proxy({
    required String name,
    required String type,
    String? now,
    @JsonKey(name: 'provider-name') String? providerName,
  }) = _Proxy;

  factory Proxy.fromJson(Map<String, Object?> json) => _$ProxyFromJson(json);
}

extension ProxyExt on Proxy {
  List<String> get searchFields => [name, type];
}

@freezed
abstract class Tun with _$Tun {
  const factory Tun({@Default(false) bool enable}) = _Tun;

  factory Tun.fromJson(Map<String, Object?> json) => _$TunFromJson(json);

  factory Tun.safeFormJson(Map<String, Object?>? json) {
    if (json == null) {
      return defaultTun;
    }
    return decodeSalvaging('tun config', json, Tun.fromJson);
  }
}

bool isUsableMixedPort(int port) => port > 0 && port <= 65535;

Object? unusableMixedPort(Object? patchJson) {
  if (patchJson is! Map) return null;
  final raw = patchJson['mixed-port'];
  return raw != null && _mixedPortFromJson(raw) != raw ? raw : null;
}

int _mixedPortFromJson(Object? value) => switch (value) {
  final num port
      when port == port.truncate() && isUsableMixedPort(port.toInt()) =>
    port.toInt(),
  _ => defaultMixedPort,
};

@freezed
abstract class ProfileOverrides with _$ProfileOverrides {
  const factory ProfileOverrides({
    @JsonKey(name: 'tailscale-dialer-proxy', includeIfNull: false)
    String? tailscaleDialerProxy,
  }) = _ProfileOverrides;

  factory ProfileOverrides.fromJson(Map<String, Object?> json) =>
      _$ProfileOverridesFromJson(json);

  factory ProfileOverrides.safeFromJson(Map<String, Object?> json) {
    return decodeSalvaging(
      'profile overrides',
      json,
      ProfileOverrides.fromJson,
    );
  }
}

/// The settings the app keeps beside the user's sing-box JSON.
@freezed
abstract class PatchClashConfig with _$PatchClashConfig {
  const factory PatchClashConfig({
    @Default(defaultMixedPort)
    @JsonKey(name: 'mixed-port', fromJson: _mixedPortFromJson)
    int mixedPort,
    @Default(false) @JsonKey(name: 'allow-lan') bool allowLan,
    @Default(Mode.rule) Mode mode,
    @Default(LogLevel.error) @JsonKey(name: 'log-level') LogLevel logLevel,
    @Default(defaultTun) @JsonKey(fromJson: Tun.safeFormJson) Tun tun,
    @JsonKey(name: 'global-ua') String? globalUa,
    @Default(true)
    @JsonKey(name: 'resource-auto-update')
    bool resourceAutoUpdate,
    @Default(24)
    @JsonKey(name: 'resource-update-interval')
    int resourceUpdateInterval,
    @Default(defaultTestUrl) @JsonKey(name: 'test-url') String testUrl,
  }) = _PatchClashConfig;

  factory PatchClashConfig.fromJson(Map<String, Object?> json) =>
      _$PatchClashConfigFromJson(json);

  factory PatchClashConfig.safeFormJson(Map<String, Object?>? json) {
    if (json == null) {
      return defaultClashConfig;
    }
    return decodeSalvaging('clash config', json, PatchClashConfig.fromJson);
  }
}

extension PatchClashConfigExt on PatchClashConfig {
  /// Resets every field [configPatchOf] patches live, leaving what only a
  /// full setup hands the Core.
  PatchClashConfig get setupOnly => copyWith(
    tun: defaultClashConfig.tun,
    mixedPort: defaultClashConfig.mixedPort,
    allowLan: defaultClashConfig.allowLan,
    mode: defaultClashConfig.mode,
    logLevel: defaultClashConfig.logLevel,
    resourceAutoUpdate: defaultClashConfig.resourceAutoUpdate,
    resourceUpdateInterval: defaultClashConfig.resourceUpdateInterval,
    testUrl: defaultClashConfig.testUrl,
  );
}
