import 'package:mew_box/common/constant.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated/core.freezed.dart';
part 'generated/core.g.dart';

@freezed
abstract class SetupParams with _$SetupParams {
  const factory SetupParams({
    @JsonKey(includeToJson: false, includeFromJson: false) SetupBase? base,
    @JsonKey(name: 'selection') required Map<String, String> selectedMap,
    required CoreOptions options,

    /// As `config.apply` takes it, since Android hands these params on as they are.
    @JsonKey(includeIfNull: false) Map<String, Object?>? host,
  }) = _SetupParams;

  factory SetupParams.fromJson(Map<String, dynamic> json) =>
      _$SetupParamsFromJson(json);
}

@freezed
abstract class CoreOptions with _$CoreOptions {
  const factory CoreOptions({
    required String testUrl,
    @Default(false) bool skipCertVerify,
    @Default(defaultDelayTestTimeout) int delayTestTimeout,
  }) = _CoreOptions;

  factory CoreOptions.fromJson(Map<String, Object?> json) =>
      _$CoreOptionsFromJson(json);
}

@freezed
abstract class SetupBase with _$SetupBase {
  const factory SetupBase({
    required String path,
    required Map<String, dynamic> overlay,
  }) = _SetupBase;
}

@freezed
abstract class ProfileBase with _$ProfileBase {
  const factory ProfileBase({
    required Map<String, dynamic> config,
    required String digest,
    @Default([]) List<String> matchRules,
    @Default(0) int proxies,
    @Default(0) int proxyGroups,
    @Default(0) int rules,
  }) = _ProfileBase;

  factory ProfileBase.fromJson(Map<String, dynamic> json) =>
      _$ProfileBaseFromJson(json);
}

@freezed
abstract class VpnOptions with _$VpnOptions {
  const factory VpnOptions({
    required bool enable,
    required int port,
    required bool ipv6,
    required bool dnsHijacking,
    required AccessControlProps accessControlProps,
    required bool allowBypass,
    required bool systemProxy,
    required List<String> bypassDomain,
    @JsonKey(name: 'routes') @Default([]) List<String> routeAddress,
    @Default(0) int mtu,
    @Default('') String congestionController,
  }) = _VpnOptions;

  factory VpnOptions.fromJson(Map<String, Object?> json) =>
      _$VpnOptionsFromJson(json);
}

extension VpnOptionsExt on VpnOptions {
  /// Only what `ServiceController.start` and `VpnService.handleStart` read.
  VpnOptions get effective {
    if (!enable) {
      return const VpnOptions(
        enable: false,
        port: 0,
        ipv6: false,
        dnsHijacking: false,
        accessControlProps: AccessControlProps(),
        allowBypass: false,
        systemProxy: false,
        bypassDomain: [],
      );
    }
    final accessControl = accessControlProps;
    final accepts = accessControl.mode == AccessControlMode.acceptSelected;
    return copyWith(
      port: systemProxy ? port : 0,
      bypassDomain: systemProxy ? bypassDomain : const [],
      accessControlProps: accessControl.enable
          ? AccessControlProps(
              enable: true,
              mode: accessControl.mode,
              acceptList: accepts ? accessControl.acceptList : const [],
              rejectList: accepts ? const [] : accessControl.rejectList,
            )
          : const AccessControlProps(),
    );
  }
}

@freezed
abstract class RouteSnapshot with _$RouteSnapshot {
  const factory RouteSnapshot({
    @Default(0) int coreEpoch,
    @Default(0) int routeVersion,
    @Default(false) bool running,
  }) = _RouteSnapshot;
}

@freezed
abstract class Delay with _$Delay {
  const factory Delay({required String name, required String url, int? value}) =
      _Delay;

  factory Delay.fromJson(Map<String, Object?> json) => _$DelayFromJson(json);
}

@freezed
abstract class OutboundIpParams with _$OutboundIpParams {
  const factory OutboundIpParams({
    @JsonKey(name: 'proxy-name') @Default('') String proxyName,
    @Default([]) List<String> urls,
    required int timeout,
  }) = _OutboundIpParams;

  factory OutboundIpParams.fromJson(Map<String, Object?> json) =>
      _$OutboundIpParamsFromJson(json);
}

@freezed
abstract class OutboundIpResult with _$OutboundIpResult {
  const factory OutboundIpResult({
    @Default('') String url,
    @Default('') String body,
    @Default(0) int delay,
    @Default([]) List<String> chains,
    String? error,
    @JsonKey(name: 'core-epoch') @Default(0) int coreEpoch,
    @JsonKey(name: 'route-version') @Default(0) int routeVersion,
  }) = _OutboundIpResult;

  factory OutboundIpResult.fromJson(Map<String, Object?> json) =>
      _$OutboundIpResultFromJson(json);
}

@freezed
abstract class ServiceCheckParams with _$ServiceCheckParams {
  const factory ServiceCheckParams({
    @JsonKey(name: 'proxy-name') @Default('') String proxyName,
    @Default([]) List<String> names,
    required int timeout,
  }) = _ServiceCheckParams;

  factory ServiceCheckParams.fromJson(Map<String, Object?> json) =>
      _$ServiceCheckParamsFromJson(json);
}

@freezed
abstract class ServiceCheckItem with _$ServiceCheckItem {
  const factory ServiceCheckItem({
    @Default('') String name,
    @Default('') String status,
    @Default('') String region,
    @Default('') String ip,
    @Default(0) int delay,
    @Default([]) List<String> chains,
    @JsonKey(name: 'checked-at') @Default(0) int checkedAt,
    @JsonKey(name: 'core-epoch') @Default(0) int coreEpoch,
    @JsonKey(name: 'route-version') @Default(0) int routeVersion,
  }) = _ServiceCheckItem;

  factory ServiceCheckItem.fromJson(Map<String, Object?> json) =>
      _$ServiceCheckItemFromJson(json);
}

@freezed
abstract class CoreMemoryStats with _$CoreMemoryStats {
  const factory CoreMemoryStats({
    @Default(0) int rss,
    int? sharedIdleBytes,
    ({int used, int limit})? bodyBytes,
    ({int used, int limit})? captureBytes,
    ({int used, int limit})? quickJsBytes,
    ({int used, int limit})? quickJsSlots,
    ({int used, int limit})? jqTreeBytes,
    ({int used, int limit})? jqSlots,
    ({int? open, int? udpFlows, int? natSlots})? connections,
    ({int used, int limit})? mainCache,
    int? mainCount,
    int? mainTableBytes,
    int? programEstimatedBytes,
    int? providerCount,
    int? providerEstimatedBytes,
    int? cachedLeafCount,
    int? cachedLeafDerBytes,
    int? recordEstimatedBytes,
    int? udpStateEstimatedBytes,
    int? cacheEntries,
    int? cacheStorageEstimatedBytes,
    ({int used, int limit})? fakeIpV4,
    ({int used, int limit})? fakeIpV6,
    int? fakeIpStorageEstimatedBytes,
    int? ipSourceBytes,
    int? asnSourceBytes,
    int? siteEstimatedBytes,
    int? siteCount,
    int? rssAnonBytes,
    int? rssFileBytes,
    int? rssShmemBytes,
    int? physicalFootprintBytes,
    int? privateCommitBytes,
    int? nativeHeapInUseBytes,
    int? nativeHeapReservedBytes,
    int? goBytes,
    ({int? workers, int? aliveTasks, int? globalQueueDepth})? runtime,
    ({
      int? rxPackets,
      int? rxDropped,
      int? txErrors,
      int? tcpAccepted,
      int? tcpRefused,
      int? tcpActive,
      int? udpPackets,
      int? udpReplies,
      int? udpOversize,
      int? udpSessions,
      int? dnsHijacked,
      int? icmpEcho,
    })?
    tun,
  }) = _CoreMemoryStats;
}

SubscriptionInfo? subscriptionInfoFormCore(Map<String, Object?>? json) {
  if (json == null) return null;
  return SubscriptionInfo(
    upload: (json['Upload'] as num?)?.toInt() ?? 0,
    download: (json['Download'] as num?)?.toInt() ?? 0,
    total: (json['Total'] as num?)?.toInt() ?? 0,
    expire: (json['Expire'] as num?)?.toInt() ?? 0,
  );
}

@freezed
abstract class ExternalProvider with _$ExternalProvider {
  const factory ExternalProvider({
    required String name,
    required String type,
    String? path,
    required int count,
    @JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore)
    SubscriptionInfo? subscriptionInfo,
    @JsonKey(name: 'vehicle-type') required String vehicleType,
    @JsonKey(name: 'update-at') required DateTime updateAt,
  }) = _ExternalProvider;

  factory ExternalProvider.fromJson(Map<String, Object?> json) =>
      _$ExternalProviderFromJson(json);
}

extension ExternalProviderExt on ExternalProvider {
  String get updatingKey => 'provider_$name';
}
