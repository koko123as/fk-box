import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/javascript.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/core/singbox/tailscale.dart';
import 'package:mew_box/models/models.dart';

const _profile = <String, Object?>{
  'dns': {
    'servers': [
      {'type': 'https', 'tag': 'remote', 'server': '1.1.1.1'},
    ],
    'rules': [
      {'rule_set': 'cn', 'server': 'remote'},
    ],
  },
  'outbounds': [
    {
      'type': 'selector',
      'tag': 'Proxy',
      'outbounds': ['hk', 'TAILSCALE'],
      'default': 'TAILSCALE',
    },
    {'type': 'vless', 'tag': 'hk'},
    {'type': 'direct', 'tag': 'direct'},
  ],
  'route': {
    'rules': [
      {'action': 'sniff'},
      {'protocol': 'dns', 'action': 'hijack-dns'},
      {'domain_suffix': 'corp.example', 'outbound': 'TAILSCALE'},
      {'rule_set': 'cn', 'outbound': 'direct'},
    ],
    'final': 'Proxy',
  },
};

const _on = TailscaleSettings(
  enable: true,
  hostname: 'phone',
  authKey: 'tskey-auth-1',
  controlUrl: 'https://hs.example.com',
  ephemeral: true,
  acceptRoutes: true,
  exitNode: '100.64.0.2',
  exitNodeAllowLanAccess: true,
  advertiseRoutes: ['192.168.1.0/24'],
);

Map<String, Object?> _run(
  Map<String, Object?> config, [
  TailscaleSettings settings = _on,
  String? detour,
]) => withSingBoxTailnet(config, (settings: settings, detour: detour));

void main() {
  group('withSingBoxTailnet', () {
    test('adds the endpoint, its DNS server and both preferred rules', () {
      final run = _run(_profile, _on, 'hk');
      expect((run['endpoints'] as List).single, {
        'type': 'tailscale',
        'tag': tailnetEndpointTag,
        'hostname': 'phone',
        'auth_key': 'tskey-auth-1',
        'control_url': 'https://hs.example.com',
        'ephemeral': true,
        'accept_routes': true,
        'exit_node': '100.64.0.2',
        'exit_node_allow_lan_access': true,
        'advertise_routes': ['192.168.1.0/24'],
        'detour': 'hk',
      });
      final dns = run['dns'] as Map;
      expect(dns['servers'], [
        {'type': 'https', 'tag': 'remote', 'server': '1.1.1.1'},
        {
          'type': 'tailscale',
          'tag': tailnetDnsTag,
          'endpoint': tailnetEndpointTag,
        },
      ]);
      expect((dns['rules'] as List).first, {
        'preferred_by': [tailnetDnsTag],
        'action': 'route',
        'server': tailnetDnsTag,
      });
      final rules = (run['route'] as Map)['rules'] as List;
      expect(rules[2], {
        'preferred_by': [tailnetEndpointTag],
        'action': 'route',
        'outbound': tailnetEndpointTag,
      });
      expect(rules[3], {
        'domain_suffix': 'corp.example',
        'outbound': tailnetEndpointTag,
      });
      expect((run['outbounds'] as List).first, {
        'type': 'selector',
        'tag': 'Proxy',
        'outbounds': ['hk', tailnetEndpointTag],
        'default': tailnetEndpointTag,
      });
    });

    test('leaves out empty fields and a detour the profile lacks', () {
      final run = _run(_profile, const TailscaleSettings(enable: true), 'gone');
      expect((run['endpoints'] as List).single, {
        'type': 'tailscale',
        'tag': tailnetEndpointTag,
      });
    });

    test('keeps the default DNS server local for a profile without one', () {
      final run = _run(const {'outbounds': []});
      expect((run['dns'] as Map)['servers'], [
        {'type': 'local', 'tag': tailnetLocalDnsTag},
        {
          'type': 'tailscale',
          'tag': tailnetDnsTag,
          'endpoint': tailnetEndpointTag,
        },
      ]);
      expect((run['route'] as Map)['rules'], hasLength(1));
    });

    test('a profile endpoint wins and takes the TAILSCALE targets', () {
      final own = {
        ..._profile,
        'endpoints': [
          {'type': 'tailscale', 'tag': 'ts-ep'},
        ],
      };
      final run = _run(own);
      expect(run['endpoints'], own['endpoints']);
      expect(run['dns'], _profile['dns']);
      expect(((run['route'] as Map)['rules'] as List)[2], {
        'domain_suffix': 'corp.example',
        'outbound': 'ts-ep',
      });
    });

    test('drops the TAILSCALE targets while Tailscale is off', () {
      final run = _run(_profile, const TailscaleSettings());
      expect(run.containsKey('endpoints'), isFalse);
      final rules = (run['route'] as Map)['rules'] as List;
      expect(rules, hasLength(3));
      expect(
        rules.any((rule) => (rule as Map)['outbound'] == 'TAILSCALE'),
        isFalse,
      );
      expect((run['outbounds'] as List).first, {
        'type': 'selector',
        'tag': 'Proxy',
        'outbounds': ['hk'],
      });
    });

    test('drops a group only TAILSCALE filled, and what names it', () {
      final config = <String, Object?>{
        'dns': {
          'servers': [
            {'type': 'https', 'tag': 'corp', 'detour': 'Tailnet'},
          ],
        },
        'outbounds': [
          {
            'type': 'selector',
            'tag': 'Tailnet',
            'outbounds': ['TAILSCALE'],
          },
          {
            'type': 'urltest',
            'tag': 'Office',
            'outbounds': ['Tailnet'],
          },
          {
            'type': 'selector',
            'tag': 'Proxy',
            'outbounds': ['Office', 'hk'],
            'default': 'Office',
          },
          {'type': 'vless', 'tag': 'hk', 'detour': 'Tailnet'},
        ],
        'route': {
          'rules': [
            {'domain_suffix': 'corp.example', 'outbound': 'Office'},
            {'rule_set': 'cn', 'outbound': 'Proxy'},
          ],
          'rule_set': [
            {'tag': 'cn', 'type': 'remote', 'download_detour': 'Tailnet'},
          ],
          'final': 'Tailnet',
        },
      };
      final run = _run(config, const TailscaleSettings());
      expect(run['outbounds'], [
        {
          'type': 'selector',
          'tag': 'Proxy',
          'outbounds': ['hk'],
        },
        {'type': 'vless', 'tag': 'hk'},
      ]);
      expect(run['route'], {
        'rules': [
          {'rule_set': 'cn', 'outbound': 'Proxy'},
        ],
        'rule_set': [
          {'tag': 'cn', 'type': 'remote'},
        ],
      });
      expect((run['dns'] as Map)['servers'], [
        {'type': 'https', 'tag': 'corp'},
      ]);
    });

    test('an outbound tagged TAILSCALE keeps its rules', () {
      final config = {
        'outbounds': [
          {'type': 'wireguard', 'tag': 'TAILSCALE'},
        ],
        'route': {
          'rules': [
            {'ip_cidr': '10.0.0.0/8', 'outbound': 'TAILSCALE'},
          ],
          'final': 'TAILSCALE',
        },
      };
      expect(resolveTailscaleTargets(config), same(config));
    });

    test('a final TAILSCALE points at the endpoint', () {
      final run = _run(const {
        'route': {'final': 'TAILSCALE'},
      });
      expect((run['route'] as Map)['final'], tailnetEndpointTag);
    });
  });

  test('tailnetProxiesOf lists groups and nodes the node can dial', () {
    final proxies = tailnetProxiesOf({
      ..._profile,
      'endpoints': [
        {'type': 'wireguard', 'tag': 'wg'},
        {'type': 'tailscale', 'tag': 'ts'},
      ],
    });
    expect(proxies.groups, {'Proxy': 'selector'});
    expect(proxies.nodes, {'hk': 'vless', 'wg': 'wireguard'});
    expect(proxies.contains('wg'), isTrue);
    expect(proxies.contains('direct'), isFalse);
  });

  test('scriptSingBoxProfile adds the node after the extension', () async {
    final merged = await scriptSingBoxProfile(
      profile: jsonEncode(_profile),
      extend: jsonEncode({
        'route': {
          'rules': [
            {'ip_cidr': '100.64.0.0/10', 'outbound': 'TAILSCALE'},
          ],
        },
      }),
      tailnet: (settings: _on, detour: null),
      runScript: handleEvaluate,
    );
    final run = jsonDecode(merged.json) as Map<String, Object?>;
    expect(findTailscaleEndpoints(run), [tailnetEndpointTag]);
    expect(
      (run['route'] as Map)['rules'],
      contains(
        equals({'ip_cidr': '100.64.0.0/10', 'outbound': tailnetEndpointTag}),
      ),
    );
  });

  group('desktop api service', () {
    const tailnet = '{"endpoints": [{"type": "tailscale", "tag": "ts"}]}';
    Map<String, Object?> decode(SingBoxConfig config) =>
        jsonDecode(config.json) as Map<String, Object?>;

    test('is added only for a tailscale endpoint on desktop', () {
      const desktop = SingBoxInjection(
        clashApiPort: 1,
        clashApiSecret: 's',
        apiServicePort: 2,
      );
      final built = buildSingBoxConfig(profile: tailnet, injection: desktop);
      expect(built.apiServiceController, '127.0.0.1:2');
      expect(built.apiServicePort, 2);
      expect(decode(built)['services'], [
        {
          'type': 'api',
          'tag': singBoxApiServiceTag,
          'listen': '127.0.0.1',
          'listen_port': 2,
          'secret': 's',
        },
      ]);
      expect(
        runningSingBoxConfig(built.json)?.apiServiceController,
        '127.0.0.1:2',
      );

      final plain = buildSingBoxConfig(profile: '{}', injection: desktop);
      expect(plain.apiServiceController, isNull);
      expect(decode(plain)['services'], isNull);

      const android = SingBoxInjection(clashApiPort: 1, clashApiSecret: 's');
      expect(
        buildSingBoxConfig(
          profile: tailnet,
          injection: android,
        ).apiServiceController,
        isNull,
      );
    });

    test('takes a new secret with the Clash API', () {
      final built = buildSingBoxConfig(
        profile: tailnet,
        injection: const SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 'old',
          apiServicePort: 2,
        ),
      ).withSecret('new');
      final config = decode(built);
      expect(
        ((config['experimental'] as Map)['clash_api'] as Map)['secret'],
        'new',
      );
      expect(((config['services'] as List).single as Map)['secret'], 'new');
      expect(built.apiServiceController, '127.0.0.1:2');
    });

    test('an elevated run shares the node state of an ordinary one', () {
      SingBoxConfig build(bool tun, String profile) => buildSingBoxConfig(
        profile: profile,
        injection: SingBoxInjection(
          clashApiPort: 1,
          clashApiSecret: 's',
          localInbounds: () => (tun: tun, mixedPort: 7890, allowLan: false),
        ),
      );
      Object? stateOf(SingBoxConfig config) =>
          ((decode(config)['endpoints'] as List).single
              as Map)['state_directory'];
      final managed = jsonEncode({
        'endpoints': [
          {'type': 'tailscale', 'tag': tailnetEndpointTag},
        ],
      });

      expect(stateOf(build(true, managed)), isNull);
      expect(stateOf(build(false, managed)), isNull);
      expect(stateOf(build(true, tailnet)), isNull);
      final placed = jsonEncode({
        'endpoints': [
          {
            'type': 'tailscale',
            'tag': tailnetEndpointTag,
            'state_directory': r'$HOME/.tailscale',
          },
        ],
      });
      expect(stateOf(build(true, placed)), r'$HOME/.tailscale');
    });
  });

  group('TailscaleSettings', () {
    test('round-trips through JSON', () {
      final settings = _on.withDetour(3, 'hk');
      final decoded = TailscaleSettings.fromJson(
        jsonDecode(jsonEncode(settings)) as Map<String, Object?>,
      );
      expect(decoded, settings);
      expect(decoded.hashCode, settings.hashCode);
      expect(decoded.detourOf(3), 'hk');
    });

    test('reads a broken entry as its default', () {
      expect(
        TailscaleSettings.fromJson(const {
          'enable': 'yes',
          'hostname': 3,
          'advertiseRoutes': ['10.0.0.0/8', 1, ''],
          'detours': {'1': 'hk', '2': ''},
        }),
        const TailscaleSettings(
          advertiseRoutes: ['10.0.0.0/8'],
          detours: {'1': 'hk'},
        ),
      );
    });

    test('keeps one detour per profile', () {
      final settings = const TailscaleSettings()
          .withDetour(1, 'hk')
          .withDetour(2, 'jp')
          .withDetour(1, null);
      expect(settings.detours, {'2': 'jp'});
      expect(settings.detourOf(null), isNull);
    });

    test('never prints the auth key', () {
      expect(_on.toString(), isNot(contains('tskey')));
    });
  });
}
