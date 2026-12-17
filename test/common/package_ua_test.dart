import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/core_install.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  test('the subscription user agent names the bundled sing-box', () {
    final info = PackageInfo(
      appName: 'MewBox',
      packageName: 'com.season.box',
      version: '1.2.3',
      buildNumber: '1',
    );

    expect(info.ua, contains('MewBox/v1.2.3'));
    expect(info.ua, contains('sing-box/$singBoxVersion'));
    expect(info.ua, isNot(contains('clash')));
  });

  test('the preset user agents carry the bundled sing-box version', () {
    expect(defaultUserAgents, everyElement(contains(singBoxVersion)));
  });
}
