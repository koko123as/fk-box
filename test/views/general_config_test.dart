import 'package:mew_box/common/common.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/plugins/sfa_settings.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/config.dart';
import 'package:mew_box/providers/database.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/config/general.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

import 'package:prism_ui/prism_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [profilesProvider.overrideWith(TestProfiles.new)],
    );
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(1000, 3000);
  });

  tearDown(() => container.dispose());

  Future<void> pumpGeneralView(
    WidgetTester tester, {
    SfaSettingsHost? sfaHost,
  }) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(child: GeneralView(sfaHost: sfaHost)),
      ),
    );
    await tester.pumpAndSettle();
  }

  PatchClashConfig config() => container.read(patchClashConfigProvider);

  testWidgets('keeps the update settings off the requests group', (
    tester,
  ) async {
    await pumpGeneralView(tester);
    final l = currentAppLocalizations;

    expect(find.widgetWithText(ListHeader, l.requests), findsOneWidget);
    expect(find.text(l.userAgent), findsOneWidget);
    expect(find.text(l.checkCertificate), findsOneWidget);
    expect(find.text(l.checkCertificateDesc), findsOneWidget);
    expect(find.text(l.autoCheckUpdate), findsNothing);
    expect(find.text(l.updateChannel), findsNothing);
  });

  testWidgets('the test URL takes only a URL', (tester) async {
    await pumpGeneralView(tester);
    final l = currentAppLocalizations;

    await tester.tap(find.text(l.testUrl));
    await tester.pumpAndSettle();
    final input = tester.widget<EditableText>(find.byType(EditableText));
    expect(input.autocorrect, isFalse);
    expect(input.enableIMEPersonalizedLearning, isFalse);
    await tester.enterText(find.byType(TextField), 'not a url');
    await tester.tap(find.text(l.submit));
    await tester.pumpAndSettle();
    expect(find.text(l.urlTip(l.testUrl)), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'https://probe.test/204');
    await tester.tap(find.text(l.submit));
    await tester.pumpAndSettle();
    expect(config().testUrl, 'https://probe.test/204');
  });

  testWidgets('the mixed port takes a port in range', (tester) async {
    await pumpGeneralView(tester);
    final l = currentAppLocalizations;

    await tester.tap(find.text(l.mixedPort));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '80');
    await tester.tap(find.text(l.submit));
    await tester.pumpAndSettle();
    expect(find.text(l.portTip(l.mixedPort)), findsOneWidget);

    await tester.enterText(find.byType(TextField), '7891');
    await tester.tap(find.text(l.submit));
    await tester.pumpAndSettle();
    expect(config().mixedPort, 7891);
  });

  testWidgets('holds the VPN service and memory groups before the logs', (
    tester,
  ) async {
    const channel = MethodChannel('test/general_sfa_settings');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => <String, Object>{SfaSettingKey.oomMemoryLimitMb: 50},
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await pumpGeneralView(tester, sfaHost: const SfaSettingsHost(channel));
    final l = currentAppLocalizations;
    double top(String title) =>
        tester.getTopLeft(find.widgetWithText(ListHeader, title)).dy;

    expect(find.text(l.vpnService), findsOneWidget);
    expect(find.text(l.memoryProtection), findsOneWidget);
    expect(top(l.connection), lessThan(top(l.vpnService)));
    expect(top(l.vpnService), lessThan(top(l.memoryProtection)));
    expect(top(l.memoryProtection), lessThan(top(l.logsAndDiagnostics)));
  });

  testWidgets('leaves the service groups out without the Android store', (
    tester,
  ) async {
    await pumpGeneralView(tester);

    expect(find.text(currentAppLocalizations.vpnService), findsNothing);
    expect(find.text(currentAppLocalizations.memoryProtection), findsNothing);
  });
}
