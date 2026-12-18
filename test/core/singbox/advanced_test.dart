import 'dart:convert';

import 'package:mew_box/common/javascript.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:flutter_test/flutter_test.dart';

const _profile = {
  'outbounds': [
    {'type': 'direct', 'tag': 'direct'},
    {
      'type': 'selector',
      'tag': 'select',
      'outbounds': ['direct'],
    },
  ],
  'route': {
    'rules': [
      {'domain': 'own.test', 'outbound': 'direct'},
    ],
    'final': 'select',
  },
  'dns': {
    'servers': [
      {'type': 'local', 'tag': 'local'},
    ],
    'final': 'local',
    'disable_cache': true,
  },
};

SingBoxAdvanced _on(SingBoxAdvancedSection section, Map<String, Object?> json) {
  return SingBoxAdvanced({
    section.key: {'enabled': true, ...json},
  });
}

void main() {
  group('the global advanced pages', () {
    test('add nothing to a profile while switched off', () {
      final advanced = SingBoxAdvanced({
        for (final section in SingBoxAdvancedSection.values)
          section.key: {
            'items': [
              {'domain': 'off.test', 'outbound': 'direct'},
            ],
            'outbounds': [
              {'type': 'block', 'tag': 'off'},
            ],
            'nameservers': ['1.1.1.1'],
          },
      });

      expect(applySingBoxAdvanced(_profile, advanced), _profile);
    });

    test('put their rules ahead and skip one the profile cannot route', () {
      final config = applySingBoxAdvanced(
        _profile,
        _on(SingBoxAdvancedSection.rules, {
          'items': [
            {
              'domain_suffix': ['ads.test'],
              'action': 'reject',
            },
            {'domain': 'missing.test', 'outbound': 'nowhere'},
            {'rule_set': 'missing', 'outbound': 'direct'},
            {'ip_is_private': true, 'outbound': 'direct'},
          ],
        }),
      );

      expect(SingBoxAddition.routeRules.of(config), [
        {
          'domain_suffix': ['ads.test'],
          'action': 'reject',
        },
        {'ip_is_private': true, 'outbound': 'direct'},
        {'domain': 'own.test', 'outbound': 'direct'},
      ]);
    });

    test('add proxies by tag and join them to every selector', () {
      final config = applySingBoxAdvanced(
        _profile,
        _on(SingBoxAdvancedSection.proxies, {
          'outbounds': [
            {'type': 'socks', 'tag': 'home', 'server': '10.0.0.1'},
          ],
          'endpoints': [
            {'type': 'wireguard', 'tag': 'wg'},
          ],
          'join_selectors': true,
        }),
      );

      expect(SingBoxAddition.outbounds.of(config), [
        {'type': 'direct', 'tag': 'direct'},
        {
          'type': 'selector',
          'tag': 'select',
          'outbounds': ['direct', 'home', 'wg'],
        },
        {'type': 'socks', 'tag': 'home', 'server': '10.0.0.1'},
      ]);
      expect(SingBoxAddition.endpoints.of(config).single['tag'], 'wg');
    });

    test('add rule sets the added rules can then name', () {
      final advanced = SingBoxAdvanced({
        SingBoxAdvancedSection.ruleSets.key: {
          'enabled': true,
          'items': [
            {
              'tag': 'ads',
              'type': 'remote',
              'format': 'binary',
              'url': 'https://a.test/ads.srs',
            },
          ],
        },
        SingBoxAdvancedSection.rules.key: {
          'enabled': true,
          'items': [
            {'rule_set': 'ads', 'action': 'reject'},
          ],
        },
      });

      final config = applySingBoxAdvanced(_profile, advanced);

      expect(singBoxTagsOf(config).ruleSets, ['ads']);
      expect(SingBoxAddition.routeRules.of(config).first, {
        'rule_set': 'ads',
        'action': 'reject',
      });
    });

    test('write the DNS servers, options and Fake-IP over the profile', () {
      final config = applySingBoxAdvanced(
        _profile,
        _on(SingBoxAdvancedSection.dns, {
          'nameservers': ['https://dns.google/dns-query', 'tls://1.1.1.1:853'],
          'bootstrap': '223.5.5.5',
          'strategy': 'ipv4_only',
          'disable_cache': false,
          'cache_capacity': 4096,
          'fakeip': true,
          'fakeip_filter': ['lan'],
          'rules': [
            {'domain': 'own.test', 'server': 'local'},
          ],
        }),
      );

      final dns = config['dns']! as Map<String, Object?>;
      expect(SingBoxAddition.dnsServers.of(config), [
        {'type': 'local', 'tag': 'local'},
        {
          'type': 'https',
          'tag': 'global-dns-1',
          'server': 'dns.google',
          'domain_resolver': 'global-dns-bootstrap',
        },
        {
          'type': 'tls',
          'tag': 'global-dns-2',
          'server': '1.1.1.1',
          'server_port': 853,
        },
        {'type': 'udp', 'tag': 'global-dns-bootstrap', 'server': '223.5.5.5'},
        {
          'type': 'fakeip',
          'tag': 'global-fakeip',
          'inet4_range': '198.18.0.0/15',
        },
      ]);
      expect(SingBoxAddition.dnsRules.of(config), [
        {'domain': 'own.test', 'server': 'local'},
        {
          'type': 'logical',
          'mode': 'and',
          'rules': [
            {
              'query_type': ['A', 'AAAA'],
            },
            {
              'domain_suffix': ['lan'],
              'invert': true,
            },
          ],
          'server': 'global-fakeip',
        },
      ]);
      expect(dns['final'], 'global-dns-1');
      expect(dns['strategy'], 'ipv4_only');
      expect(dns['disable_cache'], isFalse);
      expect(dns['cache_capacity'], 4096);
    });

    test('read the nameserver forms sing-box 1.14 takes', () {
      Map<String, Object?>? of(String address) =>
          singBoxDnsServerOf(address, tag: 't');

      expect(of('local'), {'type': 'local', 'tag': 't'});
      expect(of('dhcp://auto'), {'type': 'dhcp', 'tag': 't'});
      expect(of('dhcp://wlan0'), {
        'type': 'dhcp',
        'tag': 't',
        'interface': 'wlan0',
      });
      expect(of('8.8.8.8:5353'), {
        'type': 'udp',
        'tag': 't',
        'server': '8.8.8.8',
        'server_port': 5353,
      });
      expect(of('h3://dns.test/q'), {
        'type': 'h3',
        'tag': 't',
        'server': 'dns.test',
        'path': '/q',
      });
      expect(of('quic://[2001:db8::1]'), {
        'type': 'quic',
        'tag': 't',
        'server': '2001:db8::1',
      });
      expect(of('ftp://dns.test'), isNull);
      expect(of(' '), isNull);
    });

    test('keep what they hold and drop a switched off value', () {
      final advanced = const SingBoxAdvanced()
          .put(SingBoxAdvancedSection.rules, 'enabled', true)
          .putDnsOption(SingBoxDnsOption.optimistic, false);

      final kept = SingBoxAdvanced.parse(advanced.encode());

      expect(kept.enabled(SingBoxAdvancedSection.rules), isTrue);
      expect(kept.value(SingBoxAdvancedSection.dns, 'optimistic'), isFalse);
      expect(
        kept
            .put(SingBoxAdvancedSection.rules, 'enabled', false)
            .putDnsOption(SingBoxDnsOption.optimistic, null)
            .isEmpty,
        isTrue,
      );
      expect(SingBoxAdvanced.parse('not json').isEmpty, isTrue);
      expect(SingBoxAdvanced.parse('[]').isEmpty, isTrue);
      expect(splitSingBoxValues(' a.test, b.test\nc.test '), [
        'a.test',
        'b.test',
        'c.test',
      ]);
    });

    test('run after the script and before the profile extension', () async {
      final advanced = _on(SingBoxAdvancedSection.proxies, {
        'outbounds': [
          {'type': 'block', 'tag': 'shared'},
        ],
      });
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(_profile),
        script: 'main',
        advanced: advanced.encode(),
        extend: '{"outbounds": [{"type": "direct", "tag": "shared"}]}',
        runScript: (script, config) async {
          expect(SingBoxAddition.outbounds.of(config), hasLength(2));
          return config;
        },
      );

      final config = jsonDecode(merged.json) as Map<String, Object?>;
      expect(SingBoxAddition.outbounds.of(config).last, {
        'type': 'direct',
        'tag': 'shared',
      });
    });

    test('a profile without them runs as it was', () async {
      final merged = await scriptSingBoxProfile(
        profile: jsonEncode(_profile),
        advanced: '',
        runScript: handleEvaluate,
      );

      expect(jsonDecode(merged.json), _profile);
    });
  });
}
