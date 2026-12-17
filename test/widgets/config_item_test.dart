import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/widgets/config_item.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLocalizations appLocalizations;

  setUpAll(() async {
    appLocalizations = loadAppLocalizations(const Locale('en'));
  });

  test('an NTP server is a domain or an IP address', () {
    for (final value in ['time.apple.com', '162.159.200.1', '2606:4700::1']) {
      expect(validateHost(value, appLocalizations), isNull, reason: value);
    }
    for (final value in [
      'https://time.apple.com',
      'time.apple.com:123',
      'time..com',
      'time apple',
      '-time.com',
    ]) {
      expect(
        validateHost(value, appLocalizations),
        appLocalizations.invalidHostContent,
        reason: value,
      );
    }
  });
}
