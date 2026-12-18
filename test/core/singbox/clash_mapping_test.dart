import 'package:mew_box/core/api/core_api.dart';
import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/singbox/clash_mapping.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

JsonMap _connection(
  String id, {
  String processPath = '',
  String type = 'tun/tun-in',
  int upload = 0,
  int download = 0,
}) => {
  'id': id,
  'metadata': {
    'network': 'tcp',
    'type': type,
    'sourceIP': '172.19.0.1',
    'destinationIP': '1.1.1.1',
    'sourcePort': '51234',
    'destinationPort': '443',
    'host': 'example.com',
    'dnsMode': 'normal',
    'processPath': processPath,
  },
  'upload': upload,
  'download': download,
  'start': '2026-12-17T01:00:00.5+08:00',
  'chains': ['hk', 'Proxy'],
  'rule': 'rule_set=geosite-cn => route(direct)',
  'rulePayload': '',
};

void main() {
  test('outbound types read as the app names them', () {
    expect(proxyTypeOf('Shadowsocks'), 'ss');
    expect(proxyTypeOf('SOCKS'), 'socks5');
    expect(proxyTypeOf('VLESS'), 'vless');
    expect(proxyTypeOf('Hysteria2'), 'hysteria2');
    expect(proxyTypeOf('Reject'), 'reject');
    expect(proxyTypeOf('OpenVPN Client'), 'openvpn');
    expect(proxyTypeOf('Selector'), 'select');
    expect(proxyTypeOf('URLTest'), 'url-test');
    expect(GroupType.parse(proxyTypeOf('Selector')), GroupType.Selector);
    expect(GroupType.parse(proxyTypeOf('URLTest')), GroupType.URLTest);
  });

  test('the listing leaves GLOBAL out and orders the groups', () {
    final groups = proxyGroupsOf(
      {
        'GLOBAL': {
          'type': 'Fallback',
          'now': 'Proxy',
          'all': ['Proxy'],
        },
        'direct': {'type': 'Direct'},
        'hk': {'type': 'Shadowsocks'},
        'auto': {
          'type': 'URLTest',
          'now': 'hk',
          'all': ['hk'],
        },
        'Proxy': {
          'type': 'Selector',
          'now': '',
          'all': ['auto', 'hk', 'direct'],
        },
      },
      testUrls: {'auto': 'https://cp.cloudflare.com'},
      icons: {'Proxy': 'https://x/p.png'},
    );

    expect(groups.order, ['auto', 'Proxy']);
    expect([for (final node in groups.nodes) node.type], ['direct', 'ss']);
    final auto = groups.groups.first;
    expect(auto.type, 'url-test');
    expect(auto.now, 'hk');
    expect(auto.testUrl, 'https://cp.cloudflare.com');
    final proxy = groups.groups.last;
    expect(proxy.type, 'select');
    expect(proxy.now, isNull);
    expect(proxy.all, ['auto', 'hk', 'direct']);
    expect(proxy.testUrl, isEmpty);
    expect(proxy.icon, 'https://x/p.png');
    expect(auto.icon, isEmpty);
  });

  test('the config gives outbounds, test URLs and the mixed port', () {
    final config = decodeSingBoxConfig('''
{
  "inbounds": [
    {"type": "tun", "tag": "tun-in"},
    {"type": "mixed", "tag": "mixed-in", "listen_port": 2080}
  ],
  "outbounds": [
    {"type": "urltest", "tag": "auto", "outbounds": ["hk"]},
    {"type": "urltest", "tag": "fast", "url": "https://cp.cloudflare.com"},
    {"type": "shadowsocks", "tag": "hk"}
  ],
  "endpoints": [{"type": "wireguard", "tag": "wg"}]
}
''');

    final outbounds = outboundsOf(config);

    expect(outbounds.keys, ['auto', 'fast', 'hk', 'wg']);
    expect(testUrlsOf(outbounds), {
      'auto': singBoxDefaultTestUrl,
      'fast': 'https://cp.cloudflare.com',
    });
    expect(mixedPortOf(config), 2080);
    expect(decodeSingBoxConfig('not json'), isEmpty);
    expect(mixedPortOf(const {}), isNull);
  });

  test('a selector pick reads as a selection', () {
    final selections = selectionsOf({
      'Proxy': {'type': 'Selector', 'now': 'hk'},
      'auto': {'type': 'URLTest', 'now': 'hk'},
      'empty': {'type': 'Selector', 'now': ''},
    });

    expect(selections, {'Proxy': 'hk'});
  });

  test('a connection reads with an int id and its parts split', () {
    final ids = ConnectionIds();
    final info = connectionOf(
      _connection('uuid-1', processPath: 'com.android.chrome (10086)'),
      ids,
    );

    expect(info.id, 1);
    expect(ids.uuidOf(1), 'uuid-1');
    expect(info.network, 'tcp');
    expect(info.sourcePort, 51234);
    expect(info.destinationIp, '1.1.1.1');
    expect(info.destinationPort, 443);
    expect(info.host, 'example.com');
    expect(info.inboundType, 'tun');
    expect(info.inboundName, 'tun-in');
    expect(info.process, 'com.android.chrome');
    expect(info.processPath, 'com.android.chrome');
    expect(info.uid, 10086);
    expect(info.chains, ['hk', 'Proxy']);
    expect(info.rule, 'rule_set=geosite-cn => route(direct)');
    expect(
      info.start,
      DateTime.utc(2026, 12, 16, 17, 0, 0, 500).millisecondsSinceEpoch,
    );
  });

  test('the owner reads as a path, a user or a bare uid', () {
    final ids = ConnectionIds();
    ConnectionInfo read(String owner) =>
        connectionOf(_connection('u$owner', processPath: owner), ids);

    final desktop = read('/usr/bin/curl (alice)');
    expect(desktop.process, 'curl');
    expect(desktop.processPath, '/usr/bin/curl');
    expect(desktop.uid, isNull);
    final windows = read(r'C:\Apps\app.exe');
    expect(windows.process, 'app.exe');
    expect(windows.uid, isNull);
    final bare = read('1000');
    expect(bare.processPath, isNull);
    expect(bare.uid, 1000);
    final none = read('');
    expect(none.process, isNull);
    final mixed = connectionOf(_connection('m', type: 'mixed'), ids);
    expect(mixed.inboundName, isNull);
  });

  test('a set reads whole, then as what opened, closed and moved', () {
    final diff = ConnectionDiff(ConnectionIds());

    final first = diff.next({
      'connections': [_connection('a'), _connection('b')],
    });
    final second = diff.next({
      'connections': [
        _connection('b', upload: 10, download: 20),
        _connection('c'),
      ],
    });
    final third = diff.next({
      'connections': [
        _connection('b', upload: 10, download: 20),
        _connection('c'),
      ],
    });

    final reset = first! as ConnectionsReset;
    expect(reset.snapshot.connections.map((c) => c.id), [1, 2]);
    final delta = (second! as ConnectionsChanged).delta;
    expect(delta.opened.map((c) => c.id), [3]);
    expect(delta.closed, [1]);
    expect(delta.counters.single.id, 2);
    expect(delta.counters.single.upload, 10);
    expect(delta.counters.single.download, 20);
    expect(third, isNull);
  });

  test('a set without counters reports only what opened and closed', () {
    final diff = ConnectionDiff(ConnectionIds(), counters: false);
    diff.next({
      'connections': [_connection('a')],
    });

    final moved = diff.next({
      'connections': [_connection('a', upload: 5)],
    });

    expect(moved, isNull);
  });

  test('a closed connection gives up its id', () {
    final ids = ConnectionIds();
    ids.idOf('a');
    ids.idOf('b');

    ids.retain({'b'});

    expect(ids.uuidOf(1), isNull);
    expect(ids.uuidOf(2), 'b');
    expect(ids.idOf('a'), 3);
  });

  test('log levels map both ways', () {
    expect(clashLogLevelOf(LogLevel.warning), 'warn');
    expect(clashLogLevelOf(LogLevel.debug), 'debug');
    expect(logLevelNameOf('warn'), 'warning');
    expect(logLevelNameOf('trace'), 'debug');
    expect(logLevelNameOf('fatal'), 'error');
    final entry = logEntryOf({'type': 'warn', 'payload': 'slow'}, time: 7);
    expect(entry.level, 'warning');
    expect(entry.text, 'slow');
    expect(entry.time, 7);
  });

  test('a mode matches the config case-insensitively', () {
    const modes = ['Direct', 'Global', 'Rule'];

    expect(clashModeOf('global', modes), 'Global');
    expect(clashModeOf('rule', modes), 'Rule');
    expect(clashModeOf('script', modes), isNull);
  });
}
