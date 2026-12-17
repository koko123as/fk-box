import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'models.dart';
import 'package:prism_ui/prism_ui.dart';

part 'generated/config.freezed.dart';
part 'generated/config.g.dart';

const defaultBypassDomain = [
  '*zhihu.com',
  '*zhimg.com',
  '*jd.com',
  '100ime-iat-api.xfyun.cn',
  '*360buyimg.com',
  'localhost',
  '*.local',
  '127.*',
  '10.*',
  '172.16.*',
  '172.17.*',
  '172.18.*',
  '172.19.*',
  '172.20.*',
  '172.21.*',
  '172.22.*',
  '172.23.*',
  '172.24.*',
  '172.25.*',
  '172.26.*',
  '172.27.*',
  '172.28.*',
  '172.29.*',
  '172.30.*',
  '172.31.*',
  '192.168.*',
];

/// WinINet's entry for every host without a dot; the other platforms leave it
/// out when they write the list.
const windowsLocalBypass = '<local>';

/// The field default keeps the shared list because it must be const.
final List<String> platformDefaultBypassDomain = system.isWindows
    ? const [...defaultBypassDomain, windowsLocalBypass]
    : defaultBypassDomain;

/// `%mixed-port%` is replaced with the mixed port when the script is served.
const defaultPacScript = '''function FindProxyForURL(url, host) {
  if (isPlainHostName(host)) {
    return "DIRECT";
  }
  return "PROXY 127.0.0.1:%mixed-port%; SOCKS5 127.0.0.1:%mixed-port%; DIRECT";
}
''';

const defaultUserAgents = ['clash-verge/v2.4.2', 'ClashforWindows/0.19.23'];


const defaultAppSettingProps = AppSettingProps();
const defaultVpnProps = VpnProps();
const defaultTailscale = Tailscale();
const defaultNetworkProps = NetworkProps();
const defaultProxiesStyleProps = ProxiesStyleProps();
const defaultWindowProps = WindowProps();
const defaultAccessControlProps = AccessControlProps();
const defaultThemeProps = ThemeProps(primaryColor: defaultPrimaryColor);

HotKeyAction _defaultHotKeyAction(HotAction action, PhysicalKeyboardKey key) {
  return HotKeyAction(
    action: action,
    key: key.usbHidUsage,
    modifiers: const {KeyboardModifier.control, KeyboardModifier.alt},
  );
}

// Windows reports AltGr as Ctrl+Alt, and every letter is an AltGr character
// on some layout (@ on German Q, ś on Polish S), so a default there would fire
// while the user types.
final List<HotKeyAction> defaultHotKeyActions = system.isWindows
    ? const []
    : [
        _defaultHotKeyAction(HotAction.view, PhysicalKeyboardKey.keyV),
        _defaultHotKeyAction(HotAction.start, PhysicalKeyboardKey.keyS),
        _defaultHotKeyAction(HotAction.mode, PhysicalKeyboardKey.keyM),
        _defaultHotKeyAction(HotAction.proxy, PhysicalKeyboardKey.keyP),
        _defaultHotKeyAction(HotAction.delayTest, PhysicalKeyboardKey.keyD),
      ];

const List<DashboardWidget> defaultDashboardWidgets = [
  DashboardWidget.currentOutbound,
  DashboardWidget.networkSpeed,
  DashboardWidget.outboundMode,
  DashboardWidget.vpnButton,
  DashboardWidget.networkTakeover,
  DashboardWidget.intranetIp,
  DashboardWidget.serviceStatus,
  DashboardWidget.profiles,
  DashboardWidget.proxyGroups,
  DashboardWidget.connectionStats,
];

/// A phone starts without the VPN switch and the diagnostic cards, which stay
/// addable.
const List<DashboardWidget> androidDefaultDashboardWidgets = [
  DashboardWidget.currentOutbound,
  DashboardWidget.networkSpeed,
  DashboardWidget.outboundMode,
  DashboardWidget.profiles,
  DashboardWidget.proxyGroups,
];

/// The field default keeps the shared list because it must be const.
final List<DashboardWidget> platformDefaultDashboardWidgets = system.isAndroid
    ? androidDefaultDashboardWidgets
    : defaultDashboardWidgets;

const _legacyDefaultDashboardWidgets = {
  'networkSpeed',
  'systemProxyButton',
  'tunButton',
  'outboundMode',
  'networkDetection',
  'trafficUsage',
  'intranetIp',
};

/// The run time has no replacement: it moved onto the current outbound card,
/// as did the outbound IP, whose card became the intranet one.
const _legacyDashboardWidgets = {
  'networkDetection': DashboardWidget.intranetIp,
  'outboundModeV2': DashboardWidget.outboundMode,
  'systemProxyButton': DashboardWidget.networkTakeover,
  'tunButton': DashboardWidget.networkTakeover,
  'connections': DashboardWidget.connectionStats,
  'requests': DashboardWidget.connectionStats,
  'dnsQueries': DashboardWidget.connectionStats,
  'trafficUsage': DashboardWidget.networkSpeed,
};

const _retiredDashboardWidgets = {
  'runTime',
  'overrideDnsButton',
  'overrideNtpButton',
};

const List<DashboardWidget> dashboardSlotWidgets = [
  DashboardWidget.intranetIp,
  DashboardWidget.profiles,
  DashboardWidget.serviceStatus,
  DashboardWidget.memoryInfo,
  DashboardWidget.usageToday,
];

const dashboardSlotCount = 4;

const List<DashboardWidget> defaultDashboardSlots = [
  DashboardWidget.intranetIp,
  DashboardWidget.profiles,
  DashboardWidget.serviceStatus,
  DashboardWidget.memoryInfo,
];

/// The four column grid has no hole to leave, so [dashboardSlotWidgets] fill it.
List<DashboardWidget> dashboardSlotsFromJson(List<dynamic>? dashboardSlots) {
  final byName = DashboardWidget.values.asNameMap();
  final slots = <DashboardWidget>{
    for (final name in dashboardSlots ?? const [])
      if (dashboardSlotWidgets.contains(byName[name])) byName[name]!,
    ...dashboardSlotWidgets,
  };
  return slots.take(dashboardSlotCount).toList();
}

/// The current outbound card cannot be removed: a list without it predates it.
List<DashboardWidget> dashboardWidgetsFromJson(
  List<dynamic>? dashboardWidgets,
) {
  if (dashboardWidgets == null) {
    return platformDefaultDashboardWidgets;
  }
  final byName = DashboardWidget.values.asNameMap();
  if (dashboardWidgets.contains(DashboardWidget.currentOutbound.name)) {
    return dashboardWidgets
        .map((e) => _legacyDashboardWidgets[e] ?? byName[e])
        .nonNulls
        .toSet()
        .toList();
  }
  final names = {
    for (final name in dashboardWidgets)
      name == 'outboundModeV2' ? DashboardWidget.outboundMode.name : name,
  };
  if (names.length == _legacyDefaultDashboardWidgets.length &&
      names.containsAll(_legacyDefaultDashboardWidgets)) {
    return platformDefaultDashboardWidgets;
  }
  final kept = dashboardWidgets
      .map((e) => _legacyDashboardWidgets[e] ?? byName[e])
      .nonNulls;
  if (kept.isEmpty &&
      !dashboardWidgets.every(_retiredDashboardWidgets.contains)) {
    return platformDefaultDashboardWidgets;
  }
  return {DashboardWidget.currentOutbound, ...kept}.toList();
}


@freezed
abstract class AppSettingProps with _$AppSettingProps {
  const factory AppSettingProps({
    String? locale,
    @Default(defaultDashboardWidgets)
    @JsonKey(fromJson: dashboardWidgetsFromJson)
    List<DashboardWidget> dashboardWidgets,
    @Default(defaultDashboardSlots)
    @JsonKey(fromJson: dashboardSlotsFromJson)
    List<DashboardWidget> dashboardSlots,
    @Default(StatusCardStyle.bloom) StatusCardStyle statusCardStyle,
    @Default(true) bool statusCardExitAddress,
    @Default(false) bool memoryTrend,
    @Default(false) bool onlyStatisticsProxy,
    @Default(true) bool trafficStatistics,
    @Default(true) bool showNotificationStopAction,
    @Default(false) bool autoLaunch,
    @Default(false) bool silentLaunch,
    @Default(false) bool autoRun,
    @Default(false) bool openLogs,
    @Default(true) bool closeConnections,
    @Default(defaultDelayTestTimeout) int delayTestTimeout,
    @Default(TabAnimation.fade) TabAnimation tabAnimation,
    @Default(true) bool floatingNavigationBar,
    @Default(true) bool autoCheckUpdate,
    @Default(UpdateChannel.stable) UpdateChannel updateChannel,
    @Default(true) bool sidebarExpanded,
    @Default(true) bool minimizeOnExit,
    @Default(false) bool hidden,
    @Default(false) bool developerMode,
    @Default(RestoreStrategy.compatible) RestoreStrategy restoreStrategy,
    @Default(true) bool showTrayTitle,
    @Default(true) bool monochromeTrayIcon,
    @Default(true) bool checkCertificate,
    @Default(defaultUserAgents) List<String> userAgents,
    @Default(false) bool hideIp,
    @Default(false) bool editorLineWrap,
    @Default(EditorFontSize.standard) EditorFontSize editorFontSize,
    @Default([]) List<String> serviceOrder,
    @Default([]) List<String> disabledServices,
    @Default({}) Map<String, Map<String, double>> tableColumnWidths,
    @Default(UsagePeriod.day) UsagePeriod usagePeriod,
    @Default(RequestsViewProps()) RequestsViewProps requestsView,
  }) = _AppSettingProps;

  factory AppSettingProps.fromJson(Map<String, Object?> json) =>
      _$AppSettingPropsFromJson(json);

  factory AppSettingProps.safeFromJson(Map<String, Object?>? json) {
    if (json == null) {
      return defaultAppSettingProps;
    }
    return decodeSalvaging('app settings', json, AppSettingProps.fromJson);
  }
}

@freezed
abstract class RequestsViewProps with _$RequestsViewProps {
  const factory RequestsViewProps({
    @Default(RequestsSegment.connections) RequestsSegment segment,
    @Default({}) Map<RequestsSegment, RecordFilterProps> filters,
  }) = _RequestsViewProps;

  factory RequestsViewProps.fromJson(Map<String, Object?> json) =>
      _$RequestsViewPropsFromJson(json);
}

extension RequestsViewPropsExt on RequestsViewProps {
  RecordFilterProps filtersOf(RequestsSegment segment) =>
      filters[segment] ?? const RecordFilterProps();
}

@freezed
abstract class RecordFilterProps with _$RecordFilterProps {
  const factory RecordFilterProps({
    /// The name in the list's own status enum; null keeps all.
    String? status,
    @Default(ConnectionOrder.time) ConnectionOrder order,
    @Default([]) List<ConditionProps> conditions,
    @Default([]) List<FacetProps> facets,
  }) = _RecordFilterProps;

  factory RecordFilterProps.fromJson(Map<String, Object?> json) =>
      _$RecordFilterPropsFromJson(json);
}

@freezed
abstract class ConditionProps with _$ConditionProps {
  const factory ConditionProps({
    /// The name in the list's own field enum.
    required String field,
    required String value,
    @Default(false) bool excludes,
    @Default(ConditionMatch.contains) ConditionMatch match,
  }) = _ConditionProps;

  factory ConditionProps.fromJson(Map<String, Object?> json) =>
      _$ConditionPropsFromJson(json);
}

@freezed
abstract class FacetProps with _$FacetProps {
  const factory FacetProps({
    required RecordFacetKind kind,
    required String value,
  }) = _FacetProps;

  factory FacetProps.fromJson(Map<String, Object?> json) =>
      _$FacetPropsFromJson(json);
}

@freezed
abstract class AccessControlProps with _$AccessControlProps {
  const factory AccessControlProps({
    @Default(false) bool enable,
    @Default(AccessControlMode.rejectSelected) AccessControlMode mode,
    @Default([]) List<String> acceptList,
    @Default([]) List<String> rejectList,
    @Default(AccessSortType.none) AccessSortType sort,
    @Default(true) bool isFilterSystemApp,
    @Default(true) bool isFilterNonInternetApp,
  }) = _AccessControlProps;

  factory AccessControlProps.fromJson(Map<String, Object?> json) =>
      _$AccessControlPropsFromJson(json);
}

extension AccessControlPropsExt on AccessControlProps {
  bool get hasPackages => acceptList.isNotEmpty || rejectList.isNotEmpty;

  List<String> get currentList => switch (mode) {
    AccessControlMode.acceptSelected => acceptList,
    AccessControlMode.rejectSelected => rejectList,
  };

  AccessControlProps copyWithNewList(List<String> value) => switch (mode) {
    AccessControlMode.acceptSelected => copyWith(acceptList: value),
    AccessControlMode.rejectSelected => copyWith(rejectList: value),
  };
}

@freezed
abstract class WindowProps with _$WindowProps {
  const factory WindowProps({
    @Default(0) double width,
    @Default(0) double height,
    double? top,
    double? left,
    double? scale,
  }) = _WindowProps;

  factory WindowProps.fromJson(Map<String, Object?>? json) =>
      json == null ? const WindowProps() : _$WindowPropsFromJson(json);
}

/// Four dashboard columns at full density beside the expanded sidebar, with
/// room for the Windows and Linux title bar.
const defaultWindowSize = Size(1280, 880);

extension WindowPropsExt on WindowProps {
  Size? get savedSize {
    final size = Size(width, height);
    return size.isEmpty ? null : size;
  }

  Size get size => savedSize ?? defaultWindowSize;
}

@freezed
abstract class VpnProps with _$VpnProps {
  const factory VpnProps({
    @Default(true) bool enable,
    @Default(true) bool systemProxy,
    @Default(false) bool ipv6,
    @Default(true) bool allowBypass,
    @Default(false) bool dnsHijacking,
    @Default(defaultAccessControlProps) AccessControlProps accessControlProps,
  }) = _VpnProps;

  factory VpnProps.fromJson(Map<String, Object?>? json) =>
      json == null ? defaultVpnProps : _$VpnPropsFromJson(json);
}


@freezed
abstract class NetworkProps with _$NetworkProps {
  const factory NetworkProps({
    @Default(true) bool systemProxy,
    @Default(defaultBypassDomain) List<String> bypassDomain,
    @Default(false) bool pacMode,
    @Default(defaultPacScript) String pacScript,
  }) = _NetworkProps;

  factory NetworkProps.fromJson(Map<String, Object?>? json) =>
      json == null ? const NetworkProps() : _$NetworkPropsFromJson(json);
}

/// Reads the styles named `standard`, `icon` and `none` before they became
/// [ProxiesIconStyle.filled], [ProxiesIconStyle.plain] and
/// [ProxiesIconStyle.hidden].
ProxiesIconStyle proxiesIconStyleSafeFromJson(Object? iconStyle) {
  return switch (iconStyle) {
    'filled' || 'standard' => ProxiesIconStyle.filled,
    'plain' || 'icon' => ProxiesIconStyle.plain,
    'hidden' || 'none' => ProxiesIconStyle.hidden,
    _ => ProxiesIconStyle.filled,
  };
}

ProxyCardType proxyCardTypeSafeFromJson(Object? cardType) {
  return switch (cardType) {
    'loose' || 'expand' => ProxyCardType.loose,
    'standard' || 'shrink' => ProxyCardType.standard,
    'compact' || 'min' => ProxyCardType.compact,
    _ => ProxyCardType.standard,
  };
}

@freezed
abstract class ProxiesStyleProps with _$ProxiesStyleProps {
  const factory ProxiesStyleProps({
    @Default(ProxiesType.list) ProxiesType type,
    @Default(ProxiesSortType.none) ProxiesSortType sortType,
    @Default(ProxiesLayout.standard) ProxiesLayout layout,
    @Default(ProxiesIconStyle.filled)
    @JsonKey(fromJson: proxiesIconStyleSafeFromJson)
    ProxiesIconStyle iconStyle,
    @Default(ProxyCardType.standard)
    @JsonKey(fromJson: proxyCardTypeSafeFromJson)
    ProxyCardType cardType,
    @Default(false) bool hideTimeoutProxies,
  }) = _ProxiesStyleProps;

  factory ProxiesStyleProps.fromJson(Map<String, Object?>? json) => json == null
      ? defaultProxiesStyleProps
      : _$ProxiesStylePropsFromJson(json);
}

@freezed
abstract class TextScale with _$TextScale {
  const factory TextScale({
    @Default(false) bool enable,
    @Default(1.0) double scale,
  }) = _TextScale;

  factory TextScale.fromJson(Map<String, Object?> json) =>
      _$TextScaleFromJson(json);
}

// Older configs name one of Material's nine scheme variants instead.
@freezed
abstract class ThemeProps with _$ThemeProps {
  const factory ThemeProps({
    int? primaryColor,
    @Default(defaultPrimaryColors) List<int> primaryColors,
    @Default(ThemeMode.system) ThemeMode themeMode,
    @Default(ColorStyle.vivid) ColorStyle colorStyle,
    @Default(false) bool pureBlack,
    @Default(false) bool sidebarBlur,
    @Default(false) bool filledPrefixIcons,
    @Default(TextScale()) TextScale textScale,
    // `fontFamily` held the names of a removed enum, which old configs may
    // still carry.
    @JsonKey(name: 'systemFontFamily') String? fontFamily,
  }) = _ThemeProps;

  factory ThemeProps.fromJson(Map<String, Object?> json) =>
      _$ThemePropsFromJson(json);

  factory ThemeProps.safeFromJson(Map<String, Object?>? json) {
    if (json == null) {
      return defaultThemeProps;
    }
    return decodeSalvaging('theme settings', json, ThemeProps.fromJson);
  }
}

@freezed
abstract class Tailscale with _$Tailscale {
  const factory Tailscale({
    @Default(false) bool enable,
    @Default('') String hostname,
    @Default('') String authKey,
    @Default('') String controlUrl,
    @Default(false) bool ephemeral,
    @Default(false) bool acceptRoutes,
    @Default('') String exitNode,
    @Default(false) bool exitNodeAllowLanAccess,
  }) = _Tailscale;

  factory Tailscale.fromJson(Map<String, Object?> json) =>
      _$TailscaleFromJson(json);
}

const tailscaleOutbound = 'TAILSCALE';

extension TailscaleExt on Tailscale {
  Future<Tailscale> withDefaultHostname(
    Future<String> Function() defaultHostname,
  ) async {
    if (!enable || hostname.isNotEmpty) {
      return this;
    }
    return copyWith(hostname: await defaultHostname());
  }

  Map<String, Object> coreJson() => {
    'enable': true,
    'accept-routes': acceptRoutes,
    'ephemeral': ephemeral,
    'exit-node-allow-lan-access': exitNodeAllowLanAccess,
    if (hostname.isNotEmpty) 'hostname': hostname,
    if (authKey.isNotEmpty) 'auth-key': authKey,
    if (controlUrl.isNotEmpty) 'control-url': controlUrl,
    if (exitNode.isNotEmpty) 'exit-node': exitNode,
  };
}

String defaultTailscaleHostname(List<String> deviceNames) => deviceNames
    .map(_dnsLabel)
    .firstWhere((label) => label.contains(RegExp('[a-z]')), orElse: () => '');

// `SanitizeLabel` of tailscale's util/dnsname/dnsname.go.
String _dnsLabel(String name) => String.fromCharCodes(name.codeUnits.take(63))
    .replaceAll(RegExp(r'^[^a-zA-Z0-9]+|[^a-zA-Z0-9]+$'), '')
    .replaceAll(RegExp('[ .@_]'), '-')
    .replaceAll(RegExp('[^a-zA-Z0-9-]'), '')
    .toLowerCase();

@freezed
abstract class Config with _$Config {
  const factory Config({
    int? currentProfileId,
    @Default([]) List<HotKeyAction> hotKeyActions,
    @JsonKey(fromJson: AppSettingProps.safeFromJson)
    @Default(defaultAppSettingProps)
    AppSettingProps appSettingProps,
    DAVProps? davProps,
    @Default(defaultNetworkProps) NetworkProps networkProps,
    @Default(defaultVpnProps) VpnProps vpnProps,
    @JsonKey(fromJson: ThemeProps.safeFromJson) required ThemeProps themeProps,
    @Default(defaultProxiesStyleProps) ProxiesStyleProps proxiesStyleProps,
    // A new key opens every window once at defaultWindowSize.
    @Default(defaultWindowProps)
    @JsonKey(name: 'windowGeometry')
    WindowProps windowProps,
    @Default(defaultClashConfig) PatchClashConfig patchClashConfig,
    @Default([]) List<String> excludeSSIDs,
    @Default(defaultTailscale) Tailscale tailscale,
  }) = _Config;

  factory Config.fromJson(Map<String, Object?> json) =>
      decodeSalvaging('config', json, Config.strictFromJson);

  factory Config.strictFromJson(Map<String, Object?> json) =>
      _$ConfigFromJson(json);

  factory Config.realFromJson(Map<String, Object?>? json) {
    if (json == null) {
      return Config(
        themeProps: defaultThemeProps,
        hotKeyActions: defaultHotKeyActions,
        appSettingProps: AppSettingProps(
          dashboardWidgets: platformDefaultDashboardWidgets,
        ),
        networkProps: NetworkProps(bypassDomain: platformDefaultBypassDomain),
      );
    }
    return Config.fromJson(json);
  }
}

