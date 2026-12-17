import 'dart:convert';

import 'package:mew_box/common/constant.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:test/test.dart';

void main() {
  group('SetupParams', () {
    test('fromJson reads the selection and camel-case options', () {
      final json = {
        'selection': {'G1': 'P1'},
        'options': {'testUrl': 'http://test.com', 'skipCertVerify': true},
      };
      final params = SetupParams.fromJson(json);
      expect(params.selectedMap, {'G1': 'P1'});
      expect(params.options.testUrl, 'http://test.com');
      expect(params.options.skipCertVerify, isTrue);
    });

    test('toJson writes the selection and camel-case options', () {
      const params = SetupParams(
        selectedMap: {'G1': 'P1'},
        options: CoreOptions(testUrl: 'http://t.com'),
      );
      final json = jsonDecode(jsonEncode(params)) as Map<String, Object?>;
      expect(json['selection'], {'G1': 'P1'});
      expect(json['options'], {
        'testUrl': 'http://t.com',
        'skipCertVerify': false,
        'delayTestTimeout': defaultDelayTestTimeout,
      });
    });
  });

  group('VpnOptions.effective', () {
    const options = VpnOptions(
      enable: true,
      port: 7890,
      accessControlProps: AccessControlProps(
        enable: true,
        mode: AccessControlMode.acceptSelected,
        acceptList: ['a.app'],
        rejectList: ['b.app'],
      ),
    );

    test('tells apart every option the tunnel is built from', () {
      final changes = [
        options.copyWith(
          accessControlProps: options.accessControlProps.copyWith(
            acceptList: const ['c.app'],
          ),
        ),
        options.copyWith(
          accessControlProps: options.accessControlProps.copyWith(
            mode: AccessControlMode.rejectSelected,
          ),
        ),
        options.copyWith(enable: false),
      ];

      for (final changed in changes) {
        expect(changed.effective, isNot(options.effective));
      }
    });

    test('ignores how the app list is shown and the list not applied', () {
      final changed = options.copyWith(
        accessControlProps: options.accessControlProps.copyWith(
          rejectList: const ['c.app'],
          sort: AccessSortType.name,
          isFilterSystemApp: false,
        ),
      );

      expect(changed.effective, options.effective);
    });

    test('a TUN run ignores the mixed port', () {
      expect(options.copyWith(port: 7891).effective, options.effective);
    });

    test('ignores the access lists while access control is off', () {
      final open = options.copyWith(
        accessControlProps: options.accessControlProps.copyWith(enable: false),
      );

      expect(
        open
            .copyWith(
              accessControlProps: open.accessControlProps.copyWith(
                mode: AccessControlMode.rejectSelected,
                acceptList: const [],
              ),
            )
            .effective,
        open.effective,
      );
    });

    test('a proxy-only run reads the mixed port and no app lists', () {
      final proxyOnly = options.copyWith(enable: false);

      expect(
        proxyOnly.copyWith(port: 7891).effective,
        isNot(proxyOnly.effective),
      );
      expect(proxyOnly.effective.port, 7890);
      expect(
        proxyOnly
            .copyWith(
              accessControlProps: options.accessControlProps.copyWith(
                enable: false,
              ),
            )
            .effective,
        proxyOnly.effective,
      );
    });
  });

  group('Delay', () {
    test('fromJson and toJson', () {
      final json = {'name': 'P1', 'url': 'test.com', 'value': 42};
      final delay = Delay.fromJson(json);
      expect(delay.name, 'P1');
      expect(delay.url, 'test.com');
      expect(delay.value, 42);
      final out = delay.toJson();
      expect(out['value'], 42);
    });

    test('null value', () {
      final delay = Delay.fromJson({'name': 'P1', 'url': 'test.com'});
      expect(delay.value, null);
    });
  });
}
