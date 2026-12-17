// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../clash_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Proxy _$ProxyFromJson(Map<String, dynamic> json) => _Proxy(
  name: json['name'] as String,
  type: json['type'] as String,
  now: json['now'] as String?,
  providerName: json['provider-name'] as String?,
);

Map<String, dynamic> _$ProxyToJson(_Proxy instance) => <String, dynamic>{
  'name': instance.name,
  'type': instance.type,
  'now': instance.now,
  'provider-name': instance.providerName,
};

_Tun _$TunFromJson(Map<String, dynamic> json) =>
    _Tun(enable: json['enable'] as bool? ?? false);

Map<String, dynamic> _$TunToJson(_Tun instance) => <String, dynamic>{
  'enable': instance.enable,
};

_ProfileOverrides _$ProfileOverridesFromJson(Map<String, dynamic> json) =>
    _ProfileOverrides(
      tailscaleDialerProxy: json['tailscale-dialer-proxy'] as String?,
    );

Map<String, dynamic> _$ProfileOverridesToJson(_ProfileOverrides instance) =>
    <String, dynamic>{'tailscale-dialer-proxy': ?instance.tailscaleDialerProxy};

_PatchClashConfig _$PatchClashConfigFromJson(Map<String, dynamic> json) =>
    _PatchClashConfig(
      mixedPort: json['mixed-port'] == null
          ? defaultMixedPort
          : _mixedPortFromJson(json['mixed-port']),
      mode: $enumDecodeNullable(_$ModeEnumMap, json['mode']) ?? Mode.rule,
      logLevel:
          $enumDecodeNullable(_$LogLevelEnumMap, json['log-level']) ??
          LogLevel.error,
      tun: json['tun'] == null
          ? defaultTun
          : Tun.safeFormJson(json['tun'] as Map<String, Object?>?),
      geoXUrl: json['geox-url'] == null
          ? defaultGeoXUrl
          : _geoXUrlFromJson(json['geox-url'] as Map<String, Object?>?),
      globalUa: json['global-ua'] as String?,
      geoAutoUpdate: json['geo-auto-update'] as bool? ?? true,
      geoUpdateInterval: (json['geo-update-interval'] as num?)?.toInt() ?? 24,
      testUrl: json['test-url'] as String? ?? defaultTestUrl,
    );

Map<String, dynamic> _$PatchClashConfigToJson(_PatchClashConfig instance) =>
    <String, dynamic>{
      'mixed-port': instance.mixedPort,
      'mode': _$ModeEnumMap[instance.mode]!,
      'log-level': _$LogLevelEnumMap[instance.logLevel]!,
      'tun': instance.tun,
      'geox-url': _geoXUrlToJson(instance.geoXUrl),
      'global-ua': instance.globalUa,
      'geo-auto-update': instance.geoAutoUpdate,
      'geo-update-interval': instance.geoUpdateInterval,
      'test-url': instance.testUrl,
    };

const _$ModeEnumMap = {
  Mode.rule: 'rule',
  Mode.global: 'global',
  Mode.direct: 'direct',
};

const _$LogLevelEnumMap = {
  LogLevel.debug: 'debug',
  LogLevel.info: 'info',
  LogLevel.warning: 'warning',
  LogLevel.error: 'error',
  LogLevel.silent: 'silent',
};
