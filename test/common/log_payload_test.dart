import 'package:mew_box/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LogPayload.parse', () {
    test('keeps an untagged line as its message', () {
      final payload = LogPayload.parse('sing-box started (0.12s)');

      expect(payload.tag, '');
      expect(payload.message, 'sing-box started (0.12s)');
    });

    test('splits the tag sing-box writes before the message', () {
      final router = LogPayload.parse(
        'router: updated default interface wlan0',
      );
      final inbound = LogPayload.parse(
        'inbound/mixed[mixed-in]: inbound connection from 127.0.0.1:52341',
      );

      expect(router.tag, 'router');
      expect(router.message, 'updated default interface wlan0');
      expect(inbound.tag, 'inbound/mixed[mixed-in]');
      expect(inbound.message, 'inbound connection from 127.0.0.1:52341');
    });

    test('drops the connection id and age of a line logged for a '
        'connection', () {
      final payload = LogPayload.parse(
        '[3845934211 12ms] outbound/vless[HK 01]: outbound connection to '
        'www.google.com:443',
      );

      expect(payload.tag, 'outbound/vless[HK 01]');
      expect(payload.message, 'outbound connection to www.google.com:443');
    });

    test('keeps a message whose first word is not a tag whole', () {
      final payload = LogPayload.parse(
        '[12 1.5s] open connection to example.com:443: i/o timeout',
      );

      expect(payload.tag, '');
      expect(
        payload.message,
        'open connection to example.com:443: i/o timeout',
      );
    });
  });
}
