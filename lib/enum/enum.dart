// ignore_for_file: constant_identifier_names

import 'dart:io';

import 'package:mew_box/common/system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:prism_ui/prism_ui.dart';

enum SupportPlatform {
  Windows,
  MacOS,
  Linux,
  Android;

  static SupportPlatform get currentPlatform {
    if (system.isWindows) {
      return SupportPlatform.Windows;
    } else if (system.isMacOS) {
      return SupportPlatform.MacOS;
    } else if (Platform.isLinux) {
      return SupportPlatform.Linux;
    } else if (system.isAndroid) {
      return SupportPlatform.Android;
    }
    throw UnsupportedError('Unsupported platform: ${Platform.operatingSystem}');
  }
}

const desktopPlatforms = [
  SupportPlatform.Linux,
  SupportPlatform.MacOS,
  SupportPlatform.Windows,
];

enum GroupName { GLOBAL }

enum TrafficFeed { off, everySecond, changesOnly }

/// Why a dial failed, spelled as the Core sends it. `handshake`: the path to the
/// target opened but the exchange over it failed.
enum ConnectionFailureKind {
  timeout,
  refused,
  unreachable,
  dns,
  handshake,
  other,
}

enum GroupType {
  @JsonValue('select')
  Selector('select'),
  @JsonValue('url-test')
  URLTest('url-test'),
  @JsonValue('fallback')
  Fallback('fallback'),
  @JsonValue('load-balance')
  LoadBalance('load-balance'),
  @JsonValue('relay')
  Relay('relay'),
  @JsonValue('smart')
  Smart('smart');

  final String value;

  const GroupType(this.value);

  /// Null for a type the app has no group for.
  static GroupType? parse(String type) {
    return switch (type.toLowerCase()) {
      'url-test' || 'urltest' => URLTest,
      'select' || 'selector' => Selector,
      'fallback' => Fallback,
      'load-balance' || 'loadbalance' => LoadBalance,
      'relay' => Relay,
      'smart' => Smart,
      _ => null,
    };
  }

  static GroupType fromJson(String type) =>
      parse(type) ?? (throw FormatException('Unknown group type', type));
}

extension GroupTypeExtension on GroupType {
  static List<String> get valueList =>
      GroupType.values.map((e) => e.toString().split('.').last).toList();

  bool get isComputedSelected {
    return [
      GroupType.URLTest,
      GroupType.Fallback,
      GroupType.Smart,
    ].contains(this);
  }

  static GroupType? getGroupType(String value) {
    final index = GroupTypeExtension.valueList.indexOf(value);
    if (index == -1) return null;
    return GroupType.values[index];
  }
}

enum DelayTestPhase { queued, running }

enum Mode { rule, global, direct }

enum ViewMode { mobile, laptop, desktop }

enum LogLevel { debug, info, warning, error, silent }

enum RecordTone { neutral, success, warning, error }

enum RecordFacetKind { network, rule, app, proxy, level }

extension RecordToneExt on RecordTone {
  Color? accentColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return switch (this) {
      RecordTone.success => colorScheme.success,
      RecordTone.warning => colorScheme.warning,
      RecordTone.error => colorScheme.error,
      RecordTone.neutral => null,
    };
  }

  Color labelColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return switch (this) {
      RecordTone.neutral => colorScheme.onSurfaceVariant,
      RecordTone.success => colorScheme.onSuccessContainer,
      RecordTone.warning => colorScheme.onWarningContainer,
      RecordTone.error => colorScheme.onErrorContainer,
    };
  }

  Color labelContainerColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return switch (this) {
      RecordTone.neutral => context.raisedSurfaceLevel.colorOf(colorScheme),
      RecordTone.success => colorScheme.successContainer,
      RecordTone.warning => colorScheme.warningContainer,
      RecordTone.error => colorScheme.errorContainer,
    };
  }
}

enum TrafficUnit { B, KB, MB, GB, TB }

enum NavigationItemMode { mobile, desktop, more, moreFull }

enum ProxiesSortType { none, delay, name }

enum AccessControlMode { acceptSelected, rejectSelected }

enum AccessSortType { none, name, time }

enum ProfileType { file, url }

enum ResultType {
  @JsonValue(0)
  success,
  @JsonValue(-1)
  error,
}

enum RestoreOption { all, onlyProfiles }

enum ProxiesType { tab, list }

enum ProxiesLayout { loose, standard, tight }

enum ProxyCardType { loose, standard, compact }

enum DnsMode {
  normal,
  @JsonValue('fake-ip')
  fakeIp,
  @JsonValue('redir-host')
  redirHost,
  hosts,
}

enum KeyboardModifier {
  alt([PhysicalKeyboardKey.altLeft, PhysicalKeyboardKey.altRight]),
  capsLock([PhysicalKeyboardKey.capsLock]),
  control([PhysicalKeyboardKey.controlLeft, PhysicalKeyboardKey.controlRight]),
  fn([PhysicalKeyboardKey.fn]),
  meta([PhysicalKeyboardKey.metaLeft, PhysicalKeyboardKey.metaRight]),
  shift([PhysicalKeyboardKey.shiftLeft, PhysicalKeyboardKey.shiftRight]);

  final List<PhysicalKeyboardKey> physicalKeys;

  const KeyboardModifier(this.physicalKeys);
}

enum HotAction {
  start,
  view,
  mode,
  proxy,
  tun,
  ruleMode,
  globalMode,
  directMode,
  delayTest,
  updateProfiles,
  copyEnv,
  exit,
}

enum ProxiesIconStyle { filled, plain, hidden }

enum EditorFontSize {
  standard(16),
  large(18),
  extraLarge(20);

  final double value;

  const EditorFontSize(this.value);
}

enum AuthorizeCode { none, success, error, insecureInstallDir }

enum FunctionTag {
  updateConfig,
  updateGroups,
  applyProfile,
  savePreferences,
  changeProxy,
  autoLaunch,
  logs,
  requests,
  saveSharedFile,
  suspend,
  coreErrorNotifier,
  reloadPackages,
  networkChange,
}

enum DashboardWidget {
  currentOutbound,
  networkSpeed,
  outboundMode,
  vpnButton(platforms: [SupportPlatform.Android]),
  networkTakeover(platforms: desktopPlatforms),
  serviceStatus,
  profiles,
  proxyGroups,
  connectionStats,
  intranetIp,
  memoryInfo,
  usageToday;

  final List<SupportPlatform> platforms;

  const DashboardWidget({this.platforms = SupportPlatform.values});
}

/// How [DashboardWidget.currentOutbound] looks: its backdrop and start button.
enum StatusCardStyle { classic, bloom }

enum UsagePeriod { day, week, month }

/// A dashboard card's list, which the requests page can be opened on.
enum RequestsEntry { activeConnections, recentConnections }

/// Each largest first: the newest, the most traffic, the fastest.
enum ConnectionOrder { time, total, speed }

enum ConnectionEndReason {
  local,
  remote,
  finished,
  timeout,
  reset,
  core,
  error,
  failed,
}

enum IpType { residential, mobile, business, hosting }

enum IpQualityLevel { good, normal, risky }

enum IpFlag { vpn, proxy, tor, abuser }

enum IpQualitySource {
  identMe('ident.me'),
  ipApiCom('ip-api.com'),
  ipQuery('ipquery.io'),
  ipLocate('iplocate.io'),
  proxyCheck('proxycheck.io'),
  ipApiIs('ipapi.is');

  const IpQualitySource(this.label);

  final String label;
}

enum IpQualitySourceStatus { noType, timeout, rateLimited, failed, ipMismatch }

enum PageLabel {
  dashboard,
  proxies,
  profiles,
  tools,
  logs,
  requests,
  resources,
  usage,
}

enum TailnetPhase {
  off,

  /// The network only runs while MewBox does.
  idle,
  connecting,
  needsLogin,
  needsApproval,
  connected,
  failed,
}

enum RestoreStrategy { compatible, override }

enum TabAnimation { slide, fade }

enum UpdateChannel { stable, pre }

enum Language { javaScript, json, ini, xml, text }

enum ScrollPositionCacheKey { proxiesTabList }

enum QueryTag { proxies, access }

enum LoadingTag {
  profiles,
  scripts,
  ruleProviders,
  iconSets,
  backup_restore,
  access,
  proxies,
}

enum CoreStatus { connecting, connected, disconnected }

enum UpdatingScope { core, local }

/// Why the Android service gave up a start, by the code `ServiceStateMachine`
/// sends with its stopped report.
enum ServiceStartFailure {
  vpnPermission('vpn_permission'),
  service('service');

  final String code;

  const ServiceStartFailure(this.code);

  static ServiceStartFailure? fromCode(Object? code) =>
      values.where((it) => it.code == code).firstOrNull;
}
