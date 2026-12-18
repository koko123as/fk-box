import 'package:mew_box/common/constant.dart';
import 'package:mew_box/common/protocol.dart';
import 'package:test/test.dart';

void main() {
  test('the desktop claims its own scheme and SFA import links', () {
    expect(registeredUrlSchemes, ['mewbox', 'sing-box']);
  });

  group('LinuxProtocolRegistrationPlan', () {
    const plan = LinuxProtocolRegistrationPlan(
      schemes: protocolSchemes,
      executable: '/home/me/Apps/MewBox.AppImage',
      applicationsDir: '/home/me/.local/share/applications',
    );

    test('writes a hidden desktop entry claiming every scheme', () {
      expect(
        plan.desktopPath,
        '/home/me/.local/share/applications/$linuxUrlHandlerDesktopId',
      );
      expect(
        plan.desktopEntry,
        '[Desktop Entry]\n'
        'Type=Application\n'
        'Name=$appName\n'
        'NoDisplay=true\n'
        'Exec="/home/me/Apps/MewBox.AppImage" %u\n'
        'MimeType=x-scheme-handler/mewbox;\n',
      );
    });

    test('makes the entry the default handler for every scheme', () {
      expect(plan.xdgMimeArguments, [
        'default',
        linuxUrlHandlerDesktopId,
        'x-scheme-handler/mewbox',
      ]);
    });

    test('claims sing-box links beside the app scheme', () {
      const plan = LinuxProtocolRegistrationPlan(
        schemes: registeredUrlSchemes,
        executable: '/opt/MewBox/mewbox',
        applicationsDir: '/tmp',
      );

      expect(
        plan.desktopEntry,
        contains(
          'MimeType=x-scheme-handler/mewbox;x-scheme-handler/sing-box;\n',
        ),
      );
      expect(plan.xdgMimeArguments.skip(2), [
        'x-scheme-handler/mewbox',
        'x-scheme-handler/sing-box',
      ]);
    });

    test('escapes reserved characters in the executable path', () {
      const plan = LinuxProtocolRegistrationPlan(
        schemes: ['mewbox'],
        executable: r'/opt/my "apps"/$HOME/100%/Fl`Clash\bin',
        applicationsDir: '/tmp',
      );

      expect(plan.exec, r'"/opt/my \"apps\"/\$HOME/100%%/Fl\`Clash\\bin" %u');
    });
  });
}
