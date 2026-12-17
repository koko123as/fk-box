import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/mapping.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:test/test.dart';

T roundTrip<T>(
  Object? Function() toJson,
  T Function(Map<String, Object?> json) fromJson,
) {
  final encoded = jsonEncode(toJson());
  final decoded = jsonDecode(encoded) as Map<String, Object?>;
  return fromJson(decoded);
}

ConfigPatch _patchOf(
  PatchClashConfig config, [
  CoreOptions options = const CoreOptions(testUrl: ''),
]) => configPatchOf(
  config,
  hostCredential: 'host:secret',
  options: options,
);

void main() {
  group('GeoResource JSON', () {
    test('exposes mihomo raw config keys', () {
      expect(GeoResource.MMDB.configKey, 'mmdb');
      expect(GeoResource.ASN.configKey, 'asn');
      expect(GeoResource.GEOSITE.configKey, 'geosite');
    });

    test('parses canonical GeoResource keys from config JSON', () {
      final config = PatchClashConfig.fromJson({
        'geox-url': {
          'mmdb': 'https://example.com/mmdb',
          'asn': 'https://example.com/asn.mmdb',
          'geosite': 'https://example.com/geosite.dat',
        },
      });

      expect(config.geoXUrl, {
        GeoResource.MMDB: 'https://example.com/mmdb',
        GeoResource.ASN: 'https://example.com/asn.mmdb',
        GeoResource.GEOSITE: 'https://example.com/geosite.dat',
      });
    });

    test('parses hyphenated GeoResource keys from config JSON', () {
      final config = PatchClashConfig.fromJson({
        'geox-url': {'geo-site': 'https://example.com/legacy-geosite.dat'},
      });

      expect(config.geoXUrl, {
        GeoResource.GEOSITE: 'https://example.com/legacy-geosite.dat',
      });
    });

    test('GeoXUrl defaults use GeoResource keys', () {
      expect(defaultGeoXUrl.keys, GeoResource.values);
    });

    test('PatchClashConfig serializes geoXUrl map with lowercase keys', () {
      final json = const PatchClashConfig(
        geoXUrl: {GeoResource.GEOSITE: 'https://example.com/geosite.dat'},
      ).toJson();

      expect(json['geox-url'], {'geosite': 'https://example.com/geosite.dat'});
    });

    test('converts geoXUrl map to raw config map', () {
      const geoXUrl = {
        GeoResource.MMDB: 'https://example.com/mmdb',
        GeoResource.GEOSITE: 'https://example.com/geosite.dat',
      };

      expect(geoXUrl.raw, {
        'mmdb': 'https://example.com/mmdb',
        'geosite': 'https://example.com/geosite.dat',
      });
    });

    test('PatchClashConfig parses geoXUrl map with GeoResource keys', () {
      final config = PatchClashConfig.fromJson({
        'geox-url': {'mmdb': 'https://example.com/mmdb'},
      });

      expect(config.geoXUrl, {GeoResource.MMDB: 'https://example.com/mmdb'});
    });

    test('configPatchOf sends geoXUrl to the Core under geoxUrl', () {
      final json = _patchOf(
        const PatchClashConfig(
          geoXUrl: {
            GeoResource.MMDB: 'https://example.com/geoip.metadb',
            GeoResource.GEOSITE: 'https://example.com/geosite.dat',
          },
        ),
      ).toJson();
      expect(json['geoxUrl'], {
        'mmdb': 'https://example.com/geoip.metadb',
        'geosite': 'https://example.com/geosite.dat',
      });
    });

    test('configPatchOf sends the Core options under options', () {
      final json = _patchOf(
        const PatchClashConfig(),
        const CoreOptions(
          testUrl: 'http://t',
          skipCertVerify: true,
          delayTestTimeout: 5000,
        ),
      ).toJson();
      expect(json['options'], {
        'testUrl': 'http://t',
        'skipCertVerify': true,
        'delayTestTimeout': 5000,
      });
    });
  });

  group('AppSettingProps JSON round-trip', () {
    test('default values survive round-trip', () {
      const props = AppSettingProps();
      final restored = roundTrip(
        () => props.toJson(),
        AppSettingProps.fromJson,
      );
      expect(restored.onlyStatisticsProxy, false);
      expect(restored.autoLaunch, false);
      expect(restored.silentLaunch, false);
      expect(restored.autoRun, false);
      expect(restored.openLogs, false);
      expect(restored.closeConnections, true);
      expect(restored.tabAnimation, TabAnimation.fade);
      expect(restored.autoCheckUpdate, true);
      expect(restored.sidebarExpanded, true);
      expect(restored.minimizeOnExit, true);
      expect(restored.restoreStrategy, RestoreStrategy.compatible);
      expect(restored.userAgents, defaultUserAgents);
    });

    test('a saved outboundModeV2 card folds into outboundMode', () {
      final restored = AppSettingProps.fromJson({
        'dashboardWidgets': ['networkSpeed', 'outboundModeV2', 'outboundMode'],
      });
      expect(restored.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.networkSpeed,
        DashboardWidget.outboundMode,
      ]);

      final alone = AppSettingProps.fromJson({
        'dashboardWidgets': ['outboundModeV2', 'trafficUsage'],
      });
      expect(alone.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.outboundMode,
        DashboardWidget.networkSpeed,
      ]);
    });

    test('the usage of today is a card of its own, added only by hand', () {
      for (final defaults in [
        defaultDashboardWidgets,
        androidDefaultDashboardWidgets,
      ]) {
        expect(defaults, isNot(contains(DashboardWidget.usageToday)));
      }
      final restored = AppSettingProps.fromJson({
        'dashboardWidgets': ['currentOutbound', 'usageToday'],
      });
      expect(restored.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.usageToday,
      ]);
      expect(restored.toJson()['dashboardWidgets'], [
        'currentOutbound',
        'usageToday',
      ]);
    });

    test('the traffic usage card folds into the network speed one', () {
      final restored = AppSettingProps.fromJson({
        'dashboardWidgets': ['currentOutbound', 'trafficUsage', 'profiles'],
      });
      expect(restored.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.networkSpeed,
        DashboardWidget.profiles,
      ]);

      final both = AppSettingProps.fromJson({
        'dashboardWidgets': ['currentOutbound', 'networkSpeed', 'trafficUsage'],
      });
      expect(both.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.networkSpeed,
      ]);
    });

    test('the old default dashboard becomes the new one', () {
      final restored = AppSettingProps.fromJson({
        'dashboardWidgets': [
          'intranetIp',
          'networkSpeed',
          'systemProxyButton',
          'tunButton',
          'outboundModeV2',
          'networkDetection',
          'trafficUsage',
        ],
      });
      expect(restored.dashboardWidgets, defaultDashboardWidgets);
    });

    test('the cells of the wide grid are always four different cards a cell '
        'can hold', () {
      expect(
        AppSettingProps.fromJson({}).dashboardSlots,
        defaultDashboardSlots,
      );
      final restored = AppSettingProps.fromJson({
        'dashboardSlots': [
          'usageToday',
          'usageToday',
          'proxyGroups',
          'nonsense',
          'memoryInfo',
        ],
      });
      expect(restored.dashboardSlots, [
        DashboardWidget.usageToday,
        DashboardWidget.memoryInfo,
        DashboardWidget.intranetIp,
        DashboardWidget.profiles,
      ]);
      expect(
        roundTrip(restored.toJson, AppSettingProps.fromJson).dashboardSlots,
        restored.dashboardSlots,
      );
    });

    test(
      'the desktop memory card defaults to breakdown and remembers trend',
      () {
        expect(AppSettingProps.fromJson({}).memoryTrend, isFalse);
        final saved = roundTrip(
          const AppSettingProps(memoryTrend: true).toJson,
          AppSettingProps.fromJson,
        );
        expect(saved.memoryTrend, isTrue);
      },
    );

    test('the status card keeps its style and its exit address choice, and a '
        'style this version does not know falls back to the default one', () {
      final defaults = AppSettingProps.fromJson({});
      expect(defaults.statusCardStyle, StatusCardStyle.bloom);
      expect(defaults.statusCardExitAddress, isTrue);
      final restored = roundTrip(
        const AppSettingProps(
          statusCardStyle: StatusCardStyle.classic,
          statusCardExitAddress: false,
        ).toJson,
        AppSettingProps.fromJson,
      );
      expect(restored.statusCardStyle, StatusCardStyle.classic);
      expect(restored.statusCardExitAddress, isFalse);
      final salvaged = AppSettingProps.safeFromJson({
        'statusCardStyle': 'nonsense',
        'hideIp': true,
      });
      expect(salvaged.statusCardStyle, StatusCardStyle.bloom);
      expect(salvaged.hideIp, isTrue);
    });

    test('the requests page keeps what was picked on it, and an older config '
        'opens it as before', () {
      expect(
        AppSettingProps.fromJson({}).requestsView,
        const RequestsViewProps(),
      );
      const view = RequestsViewProps(
        segment: RequestsSegment.dns,
        filters: {
          RequestsSegment.connections: RecordFilterProps(
            status: 'active',
            order: ConnectionOrder.speed,
            conditions: [
              ConditionProps(
                field: 'host',
                value: 'ads',
                excludes: true,
                match: ConditionMatch.equals,
              ),
            ],
            facets: [FacetProps(kind: RecordFacetKind.app, value: 'curl')],
          ),
        },
      );
      final restored = roundTrip(
        const AppSettingProps(requestsView: view).toJson,
        AppSettingProps.fromJson,
      );
      expect(restored.requestsView, view);
      final salvaged = AppSettingProps.safeFromJson({
        'requestsView': {'segment': 'nonsense'},
        'hideIp': true,
      });
      expect(salvaged.requestsView.segment, RequestsSegment.connections);
      expect(salvaged.hideIp, isTrue);
    });

    test('an old dashboard emptied of cards keeps only the current '
        'outbound', () {
      for (final saved in [
        <String>[],
        ['runTime'],
      ]) {
        final restored = AppSettingProps.fromJson({'dashboardWidgets': saved});
        expect(restored.dashboardWidgets, [DashboardWidget.currentOutbound]);
      }
    });

    test('the outbound IP card left its place to the intranet one', () {
      final restored = AppSettingProps.fromJson({
        'dashboardWidgets': [
          'currentOutbound',
          'networkDetection',
          'profiles',
          'intranetIp',
        ],
      });
      expect(restored.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.intranetIp,
        DashboardWidget.profiles,
      ]);
    });

    test('a changed old dashboard keeps its cards behind the current '
        'outbound', () {
      final restored = AppSettingProps.fromJson({
        'dashboardWidgets': [
          'profiles',
          'connections',
          'requests',
          'runTime',
          'tunButton',
          'vpnButton',
        ],
      });
      expect(restored.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.profiles,
        DashboardWidget.connectionStats,
        DashboardWidget.networkTakeover,
        DashboardWidget.vpnButton,
      ]);
    });

    test('every dashboard widget survives round-trip', () {
      const props = AppSettingProps(dashboardWidgets: DashboardWidget.values);
      final restored = roundTrip(props.toJson, AppSettingProps.fromJson);
      expect(restored.dashboardWidgets, DashboardWidget.values);
    });

    test('custom values survive round-trip', () {
      const props = AppSettingProps(
        locale: 'zh_CN',
        onlyStatisticsProxy: true,
        autoLaunch: true,
        closeConnections: false,
        userAgents: ['CustomUA/1.0'],
      );
      final restored = roundTrip(
        () => props.toJson(),
        AppSettingProps.fromJson,
      );
      expect(restored.locale, 'zh_CN');
      expect(restored.onlyStatisticsProxy, true);
      expect(restored.autoLaunch, true);
      expect(restored.closeConnections, false);
      expect(restored.userAgents, ['CustomUA/1.0']);
    });

    test('safeFromJson returns default on null', () {
      final result = AppSettingProps.safeFromJson(null);
      expect(result, isA<AppSettingProps>());
      expect(result.onlyStatisticsProxy, false);
    });

    test('safeFromJson returns default on invalid JSON', () {
      final result = AppSettingProps.safeFromJson({'invalid': 'data'});
      expect(result, isA<AppSettingProps>());
    });
  });

  group('WindowProps JSON round-trip', () {
    test('default values', () {
      const props = WindowProps();
      expect(props.width, 0);
      expect(props.height, 0);
      expect(props.top, null);
      expect(props.left, null);
    });

    test('fromJson handles null', () {
      final props = WindowProps.fromJson(null);
      expect(props.width, 0);
    });

    test('size extension falls back to the default window size', () {
      const props = WindowProps();
      expect(props.savedSize, isNull);
      expect(props.size, defaultWindowSize);
    });

    test('size extension uses actual values', () {
      const props = WindowProps(width: 800, height: 600);
      expect(props.size.width, 800);
      expect(props.size.height, 600);
    });

    test('round-trip with values', () {
      const props = WindowProps(width: 1024, height: 768, top: 100, left: 200);
      final restored = roundTrip(() => props.toJson(), WindowProps.fromJson);
      expect(restored.width, 1024);
      expect(restored.height, 768);
      expect(restored.top, 100);
      expect(restored.left, 200);
    });
  });

  group('VpnProps JSON round-trip', () {
    test('default values', () {
      const props = VpnProps();
      expect(props.enable, true);
      expect(props.systemProxy, true);
      expect(props.ipv6, false);
      expect(props.allowBypass, true);
      expect(props.dnsHijacking, false);
      expect(props.accessControlProps.enable, false);
    });

    test('fromJson handles null', () {
      final props = VpnProps.fromJson(null);
      expect(props.enable, true);
    });

    test('round-trip with custom values', () {
      const accessControl = AccessControlProps(
        enable: true,
        mode: AccessControlMode.acceptSelected,
      );
      const props = VpnProps(
        enable: false,
        systemProxy: false,
        ipv6: true,
        accessControlProps: accessControl,
      );
      final restored = roundTrip(() => props.toJson(), VpnProps.fromJson);
      expect(restored.enable, false);
      expect(restored.systemProxy, false);
      expect(restored.ipv6, true);
    });
  });

  group('NetworkProps JSON round-trip', () {
    test('default values', () {
      const props = NetworkProps();
      expect(props.systemProxy, true);
      expect(props.bypassDomain, defaultBypassDomain);
    });

    test(
      'the default bypass covers 172.16.0.0/12 and no public 172 address',
      () {
        bool bypassed(String host) => defaultBypassDomain.any(
          (pattern) => RegExp(
            '^${RegExp.escape(pattern).replaceAll(r'\*', '.*')}\$',
          ).hasMatch(host),
        );

        for (var octet = 0; octet < 256; octet++) {
          expect(
            bypassed('172.$octet.1.1'),
            octet >= 16 && octet < 32,
            reason: '172.$octet.1.1',
          );
        }
      },
    );

    test('round-trip with custom values', () {
      const props = NetworkProps(
        systemProxy: false,
        bypassDomain: ['example.com'],
      );
      final restored = roundTrip(() => props.toJson(), NetworkProps.fromJson);
      expect(restored.systemProxy, false);
      expect(restored.bypassDomain, ['example.com']);
    });
  });

  group('Tailscale default hostname', () {
    const enabled = Tailscale(enable: true);

    Future<Object?> sentFor(
      List<String> names, [
      Tailscale base = enabled,
    ]) async {
      final tailscale = await base.withDefaultHostname(
        () async => defaultTailscaleHostname(names),
      );
      return tailscale.coreJson()['hostname'];
    }

    test('sanitizes the device name as tailscale does', () async {
      expect(
        await sentFor(["John's Mi_11.Pro", 'M2011K2C']),
        'johns-mi-11-pro',
      );
      expect(await sentFor(['(Pixel 8) ']), 'pixel-8');
      expect(await sentFor(['我的 Xiaomi 11']), 'xiaomi-11');
      expect(await sentFor(['${'a' * 62} b']), 'a' * 62);
      expect(await sentFor(['b' * 80]), 'b' * 63);
    });

    test('takes the model when the device name leaves no letter', () async {
      expect(await sentFor(['我的手机', 'M2011K2C']), 'm2011k2c');
      expect(await sentFor(['小米11', 'M2011K2C']), 'm2011k2c');
      expect(await sentFor(['', 'Pixel 8']), 'pixel-8');
      expect(await sentFor(['手机', '']), isNull);
      expect(await sentFor([]), isNull);
    });

    test('keeps the name the user entered', () async {
      const named = Tailscale(enable: true, hostname: 'My_Laptop');
      expect(await sentFor(['Pixel 8'], named), 'My_Laptop');
    });

    test('asks for no name while off', () async {
      Future<String> unexpected() => throw StateError('asked');
      const off = Tailscale();
      expect(await off.withDefaultHostname(unexpected), off);
    });
  });

  group('PatchClashConfig JSON round-trip', () {
    test('defaults match Clash patch defaults', () {
      const config = PatchClashConfig();

      expect(config.mixedPort, defaultMixedPort);
      expect(config.mode, Mode.rule);
      expect(config.tun.enable, isFalse);
      expect(config.testUrl, defaultTestUrl);
      expect(config.geoAutoUpdate, isTrue);
      expect(config.geoUpdateInterval, 24);
    });

    test(
      'missing geo auto-update uses the default and saved false stays off',
      () {
        expect(PatchClashConfig.fromJson({}).geoAutoUpdate, isTrue);
        expect(PatchClashConfig.safeFormJson(null).geoAutoUpdate, isTrue);
        final saved = PatchClashConfig.fromJson({'geo-auto-update': false});
        expect(saved.geoAutoUpdate, isFalse);
        expect(
          roundTrip(saved.toJson, PatchClashConfig.fromJson).geoAutoUpdate,
          isFalse,
        );
      },
    );

    test('custom values survive round-trip', () {
      const config = PatchClashConfig(
        mixedPort: 7899,
        mode: Mode.global,
        logLevel: LogLevel.debug,
        tun: Tun(enable: true),
        globalUa: 'ua',
        testUrl: 'https://probe.test/204',
      );

      final restored = roundTrip(
        () => config.toJson(),
        PatchClashConfig.fromJson,
      );

      expect(restored, config);
    });

  });

  group('PatchClashConfig mixed port', () {
    test('a stored 0 or a part of a port reads as the default', () {
      for (final stored in <Object>[0, 0.5, -1, 70000, '7890']) {
        expect(
          PatchClashConfig.fromJson({'mixed-port': stored}).mixedPort,
          defaultMixedPort,
          reason: '$stored',
        );
        expect(unusableMixedPort({'mixed-port': stored}), stored);
      }
    });

  });

  group('PatchClashConfig.setupOnly', () {
    test('drops every field the update params patch live', () {
      final live = defaultClashConfig.copyWith(
        tun: const Tun(enable: true),
        mixedPort: 8899,
        mode: Mode.global,
        logLevel: LogLevel.debug,
        geoAutoUpdate: false,
        geoUpdateInterval: 6,
        geoXUrl: {...defaultGeoXUrl, GeoResource.MMDB: 'https://mmdb.test'},
        testUrl: 'https://probe.test/204',
      );

      final defaults = defaultClashConfig.toJson();
      final liveKeys = _patchOf(defaultClashConfig)
          .toJson()
          .keys
          .map(
            (key) => key.replaceAllMapped(
              RegExp('[A-Z]'),
              (match) => '-${match[0]!.toLowerCase()}',
            ),
          )
          .where(defaults.containsKey);
      expect(liveKeys, isNotEmpty);
      for (final key in liveKeys) {
        expect(live.toJson()[key], isNot(defaults[key]), reason: key);
        expect(live.setupOnly.toJson()[key], defaults[key], reason: key);
      }
      expect(live.setupOnly, defaultClashConfig.setupOnly);
    });

    test('keeps the user agent, which only a full setup carries', () {
      final config = defaultClashConfig.copyWith(globalUa: 'ua');

      expect(_patchOf(config), _patchOf(defaultClashConfig));
      expect(config.setupOnly, isNot(defaultClashConfig.setupOnly));
    });

  });

  group('ProxiesStyleProps JSON round-trip', () {
    test('default values', () {
      const props = ProxiesStyleProps();
      expect(props.type, ProxiesType.list);
      expect(props.sortType, ProxiesSortType.none);
      expect(props.layout, ProxiesLayout.standard);
    });

    test('round-trip with custom values', () {
      const props = ProxiesStyleProps(
        type: ProxiesType.tab,
        sortType: ProxiesSortType.delay,
      );
      final restored = roundTrip(
        () => props.toJson(),
        ProxiesStyleProps.fromJson,
      );
      expect(restored.type, ProxiesType.tab);
      expect(restored.sortType, ProxiesSortType.delay);
    });

    test('reads the icon styles saved under their former names', () {
      expect(
        ProxiesStyleProps.fromJson({'iconStyle': 'standard'}).iconStyle,
        ProxiesIconStyle.filled,
      );
      expect(
        ProxiesStyleProps.fromJson({'iconStyle': 'icon'}).iconStyle,
        ProxiesIconStyle.plain,
      );
      expect(
        ProxiesStyleProps.fromJson({'iconStyle': 'none'}).iconStyle,
        ProxiesIconStyle.hidden,
      );
    });

    test('falls back to the default icon style', () {
      expect(ProxiesStyleProps.fromJson({}).iconStyle, ProxiesIconStyle.filled);
      expect(
        ProxiesStyleProps.fromJson({'iconStyle': 'nonsense'}).iconStyle,
        ProxiesIconStyle.filled,
      );
    });

    test('round-trips every icon style under its own name', () {
      for (final style in ProxiesIconStyle.values) {
        final restored = roundTrip(
          () => ProxiesStyleProps(iconStyle: style).toJson(),
          ProxiesStyleProps.fromJson,
        );
        expect(restored.iconStyle, style);
      }
    });

    test('reads the card sizes saved under their former names', () {
      for (final (saved, cardType) in [
        ('expand', ProxyCardType.loose),
        ('shrink', ProxyCardType.standard),
        ('min', ProxyCardType.compact),
        ('nonsense', ProxyCardType.standard),
      ]) {
        expect(
          ProxiesStyleProps.fromJson({'cardType': saved}).cardType,
          cardType,
        );
      }
    });

    test('round-trips every card size under its own name', () {
      for (final cardType in ProxyCardType.values) {
        final restored = roundTrip(
          () => ProxiesStyleProps(cardType: cardType).toJson(),
          ProxiesStyleProps.fromJson,
        );
        expect(restored.cardType, cardType);
      }
    });

    test('round-trip keeps the timed-out node filter', () {
      final restored = roundTrip(
        () => const ProxiesStyleProps(hideTimeoutProxies: true).toJson(),
        ProxiesStyleProps.fromJson,
      );
      expect(restored.hideTimeoutProxies, true);
    });
  });

  group('ThemeProps JSON round-trip', () {
    test('default values', () {
      const props = ThemeProps();
      expect(props.primaryColor, null);
      expect(props.primaryColors, defaultPrimaryColors);
      expect(props.themeMode, ThemeMode.system);
      expect(props.pureBlack, false);
      expect(props.textScale.scale, 1.0);
    });

    test('safeFromJson returns default on null', () {
      final result = ThemeProps.safeFromJson(null);
      expect(result.themeMode, ThemeMode.system);
    });

    test('round-trip with custom values', () {
      const props = ThemeProps(
        primaryColor: 0xFF123456,
        themeMode: ThemeMode.light,
        pureBlack: true,
        textScale: TextScale(enable: true, scale: 1.5),
      );
      final restored = roundTrip(() => props.toJson(), ThemeProps.fromJson);
      expect(restored.primaryColor, 0xFF123456);
      expect(restored.themeMode, ThemeMode.light);
      expect(restored.pureBlack, true);
      expect(restored.textScale.scale, 1.5);
    });

    test('ignores the removed liquid glass setting', () {
      for (final value in [true, false, 'none', 'standard', 'ultra']) {
        final theme = ThemeProps.fromJson({'liquidGlass': value});
        expect(theme, ThemeProps.fromJson(const {}));
        expect(theme.toJson(), isNot(contains('liquidGlass')));
      }
    });

    test('keeps the floating bottom bar choice, floating by default', () {
      expect(AppSettingProps.fromJson(const {}).floatingNavigationBar, isTrue);
      for (final value in [true, false]) {
        expect(
          roundTrip(
            AppSettingProps(floatingNavigationBar: value).toJson,
            AppSettingProps.fromJson,
          ).floatingNavigationBar,
          value,
        );
      }
    });
  });

  group('AccessControlProps', () {
    test('currentList returns acceptList in acceptSelected mode', () {
      const props = AccessControlProps(
        enable: true,
        mode: AccessControlMode.acceptSelected,
        acceptList: ['app1', 'app2'],
        rejectList: ['app3'],
      );
      expect(props.currentList, ['app1', 'app2']);
    });

    test('currentList returns rejectList in rejectSelected mode', () {
      const props = AccessControlProps(
        enable: true,
        mode: AccessControlMode.rejectSelected,
        acceptList: ['app1'],
        rejectList: ['app3', 'app4'],
      );
      expect(props.currentList, ['app3', 'app4']);
    });
  });

  group('VpnProps', () {
    test('a save from a build with root mode still loads its VPN settings', () {
      final config = Config.fromJson({
        'vpnProps': {'rootTun': true, 'dnsHijacking': true, 'ipv6': true},
      });

      expect(config.vpnProps, const VpnProps(dnsHijacking: true, ipv6: true));
    });
  });

  group('Config composite serialization', () {
    test('DAVProps obfuscates and restores its password', () {
      const props = DAVProps(
        uri: 'https://dav.example.com',
        user: 'user',
        password: '密碼-🔐',
      );

      final json = props.toJson();

      expect(json['password'], startsWith('v1.'));
      expect(json['password'], isNot(contains('密碼')));
      expect(DAVProps.fromJson(json), props);
      expect(props.toString(), isNot(contains('密碼')));
      expect(props.toString(), contains('password: ***'));
    });

    test('DAVProps accepts and rewrites a legacy plain-text password', () {
      final props = DAVProps.fromJson({
        'uri': 'https://dav.example.com',
        'user': 'user',
        'password': 'legacy-secret',
        'fileName': 'backup.zip',
      });

      expect(props.password, 'legacy-secret');
      expect(props.toJson()['password'], startsWith('v1.'));
      expect(props.toJson()['password'], isNot(contains('legacy-secret')));
    });

    test('DAVProps rejects a damaged obfuscated password', () {
      final props = DAVProps.fromJson({
        'uri': 'https://dav.example.com',
        'user': 'user',
        'password': 'v1.invalid.invalid',
        'fileName': 'backup.zip',
      });

      expect(props.password, isEmpty);
    });

    test('default Config round-trip', () {
      const config = Config(themeProps: ThemeProps());
      final restored = roundTrip(() => config.toJson(), Config.fromJson);
      expect(restored.currentProfileId, null);
      expect(restored.networkProps.systemProxy, true);
      expect(restored.vpnProps.enable, true);
      expect(restored.hotKeyActions, isEmpty);
    });

    test('drops only the dashboard cards it does not know', () {
      final props = AppSettingProps.safeFromJson({
        'dashboardWidgets': ['currentOutbound', 'futureCard', 'proxyGroups'],
        'hideIp': true,
      });

      expect(props.dashboardWidgets, [
        DashboardWidget.currentOutbound,
        DashboardWidget.proxyGroups,
      ]);
      expect(props.hideIp, true);
    });

    test('restores the default dashboard when it knows none of the cards', () {
      final props = AppSettingProps.safeFromJson({
        'dashboardWidgets': ['futureCard', 'otherFutureCard'],
        'hideIp': true,
      });

      expect(props.dashboardWidgets, defaultDashboardWidgets);
      expect(props.hideIp, true);
    });

    test('drops the dashboard cards of the retired override toggles', () {
      expect(
        dashboardWidgetsFromJson([
          'overrideDnsButton',
          'memoryInfo',
          'overrideNtpButton',
        ]),
        [DashboardWidget.currentOutbound, DashboardWidget.memoryInfo],
      );
    });

    test('fromJson keeps everything but the values it cannot read', () {
      final json = <String, Object?>{
        'currentProfileId': 'one',
        'appSettingProps': {'locale': 1, 'delayTestTimeout': 3},
        'vpnProps': {
          'ipv6': 'yes',
          'accessControlProps': {
            'enable': true,
            'mode': 'future',
            'acceptList': ['a', 1],
          },
        },
        'patchClashConfig': {
          'mixed-port': 7891,
          'mode': 'future',
          'tun': {'enable': true, 'stack': 'future'},
        },
        'hotKeyActions': [
          {'action': 'future'},
          {'action': 'mode', 'key': 1},
        ],
      };

      expect(() => Config.strictFromJson(json), throwsA(anything));
      final config = Config.fromJson(json);
      expect(config.currentProfileId, isNull);
      expect(config.appSettingProps.locale, isNull);
      expect(config.appSettingProps.delayTestTimeout, 3);
      expect(config.vpnProps.ipv6, false);
      expect(config.vpnProps.accessControlProps.enable, true);
      expect(
        config.vpnProps.accessControlProps.mode,
        AccessControlMode.rejectSelected,
      );
      expect(config.vpnProps.accessControlProps.acceptList, ['a']);
      expect(config.patchClashConfig.mixedPort, 7891);
      expect(config.patchClashConfig.mode, Mode.rule);
      expect(config.patchClashConfig.tun.enable, true);
      expect(config.hotKeyActions, [
        const HotKeyAction(action: HotAction.mode, key: 1),
      ]);
    });

    test('realFromJson handles null', () {
      final result = Config.realFromJson(null);
      expect(result.appSettingProps.onlyStatisticsProxy, false);
    });

    test('a fresh config ships valid, distinct default hotkeys', () {
      final defaults = Config.realFromJson(null).hotKeyActions;

      expect(
        defaults.map((action) => action.action),
        Platform.isWindows
            ? isEmpty
            : [
                HotAction.view,
                HotAction.start,
                HotAction.mode,
                HotAction.proxy,
                HotAction.delayTest,
              ],
      );
      for (final action in defaults) {
        expect(
          isValidHotKey(action.modifiers, action.key),
          isTrue,
          reason: action.action.name,
        );
      }
      expect(
        defaults.map((action) => action.key).toSet(),
        hasLength(defaults.length),
      );
    });

    test('only a fresh Windows config bypasses hosts without a dot', () {
      expect(
        Config.realFromJson(null).networkProps.bypassDomain,
        Platform.isWindows
            ? [...defaultBypassDomain, windowsLocalBypass]
            : defaultBypassDomain,
      );
    });

    test('a saved bypass list is kept as saved', () {
      final config = Config.realFromJson({
        'themeProps': const ThemeProps().toJson(),
        'networkProps': {'bypassDomain': defaultBypassDomain},
      });

      expect(config.networkProps.bypassDomain, defaultBypassDomain);
    });

    test('full config round-trip', () {
      const config = Config(
        currentProfileId: 42,
        hotKeyActions: [],
        appSettingProps: AppSettingProps(locale: 'en', autoLaunch: true),
        networkProps: NetworkProps(systemProxy: false),
        vpnProps: VpnProps(enable: false),
        themeProps: ThemeProps(
          primaryColor: 0xFF00FF00,
          themeMode: ThemeMode.system,
        ),
        windowProps: WindowProps(width: 1280, height: 720),
      );
      final restored = roundTrip(() => config.toJson(), Config.fromJson);
      expect(restored.currentProfileId, 42);
      expect(restored.appSettingProps.locale, 'en');
      expect(restored.appSettingProps.autoLaunch, true);
      expect(restored.networkProps.systemProxy, false);
      expect(restored.vpnProps.enable, false);
      expect(restored.windowProps.width, 1280);
      expect(restored.windowProps.height, 720);
    });

    test('a window saved under the old key opens at the default size', () {
      final config = Config.fromJson({
        'themeProps': const ThemeProps().toJson(),
        'windowProps': const WindowProps(
          width: 680,
          height: 580,
          left: 10,
          top: 20,
        ).toJson(),
      });
      expect(config.windowProps, defaultWindowProps);
      expect(config.windowProps.size, defaultWindowSize);
    });
  });
}
