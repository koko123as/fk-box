import 'dart:convert';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encoding helpers round-trip structured data', () async {
    final encoded = jsonEncode({
      'name': 'MewBox',
      'values': [1, true, null],
    });
    final decoded = await decodeJSONTask<Map<String, dynamic>>(encoded);

    expect(decoded['name'], 'MewBox');
    expect(decoded['values'], [1, true, null]);
  });

  group('configCountsOf', () {
    test('counts the groups, proxies, rules and rule sets of sing-box', () {
      final counts = configCountsOf({
        'outbounds': [
          {'type': 'selector', 'tag': 'Proxy'},
          {'type': 'urltest', 'tag': 'auto'},
          {'type': 'vless', 'tag': 'hk'},
          {'type': 'hysteria2', 'tag': 'jp'},
          {'type': 'direct', 'tag': 'direct'},
          {'type': 'block', 'tag': 'block'},
          {'type': 'dns', 'tag': 'dns-out'},
        ],
        'endpoints': [
          {'type': 'wireguard', 'tag': 'wg'},
          {'type': 'tailscale', 'tag': 'ts'},
        ],
        'route': {
          'rules': [
            {'clash_mode': 'Direct', 'outbound': 'direct'},
            {'rule_set': 'geosite-cn', 'outbound': 'direct'},
            {'ip_is_private': true, 'outbound': 'direct'},
          ],
          'rule_set': [
            {'type': 'remote', 'tag': 'geosite-cn'},
          ],
        },
      });

      expect(counts, (groups: 2, proxies: 4, rules: 3, ruleSets: 1));
    });

    test('an empty or malformed config counts nothing', () {
      const none = (groups: 0, proxies: 0, rules: 0, ruleSets: 0);
      expect(configCountsOf(const {}), none);
      expect(
        configCountsOf({
          'outbounds': {'type': 'vless'},
          'endpoints': 'wg',
          'route': ['rules'],
        }),
        none,
      );
      expect(
        configCountsOf({
          'outbounds': [
            'vless',
            {'tag': 'untyped'},
          ],
          'route': {'rules': 'all', 'rule_set': null},
        }),
        none,
      );
    });

    test('ignores the keys of a Clash config', () {
      expect(
        configCountsOf({
          'proxies': [{}],
          'proxy-groups': [{}, {}],
          'rules': ['MATCH,DIRECT'],
        }),
        (groups: 0, proxies: 0, rules: 0, ruleSets: 0),
      );
    });
  });

  test('log and list tasks produce stable mapped output', () async {
    final logs = [
      const Log(
        logLevel: LogLevel.info,
        payload: 'first',
        dateTime: '2026-07-26 10:00:00',
      ),
      const Log(
        logLevel: LogLevel.error,
        payload: 'second',
        dateTime: '2026-07-26 10:00:01',
      ),
    ];

    final encoded = await encodeLogsTask(logs);

    expect(encoded, contains('first'));
    expect(encoded, contains('\n'));
  });
}
