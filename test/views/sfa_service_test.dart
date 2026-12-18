import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/plugins/sfa_settings.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:mew_box/views/config/sfa_service.dart';

import '../helpers/host_scaffold.dart';
import '../helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test/sfa_settings');
  const host = SfaSettingsHost(channel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late ProviderContainer container;
  late Map<String, Object> stored;
  late List<MethodCall> calls;

  setUp(() {
    container = ProviderContainer();
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(1200, 1000);
    stored = {
      SfaSettingKey.allowBypass: false,
      SfaSettingKey.oomKillerEnabled: false,
      SfaSettingKey.oomMemoryLimitMb: 50,
      'pin_shortcut_supported': true,
    };
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'set') {
        final args = call.arguments as Map<Object?, Object?>;
        stored[args['key']! as String] = args['value']!;
      }
      if (call.method == 'requestPinShortcut') return true;
      return stored;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    container.dispose();
  });

  Future<void> pumpSection(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: HostScaffold(
            body: ListView(children: const [SfaServiceSection(host: host)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the service options the store holds', (tester) async {
    await pumpSection(tester);
    final l = currentAppLocalizations;

    expect(find.text(l.vpnService), findsOneWidget);
    expect(find.text(l.allowBypass), findsOneWidget);
    expect(find.text(l.dynamicNotification), findsOneWidget);
    expect(find.text(l.addToggleShortcut), findsOneWidget);
    expect(find.text(l.memoryProtection), findsOneWidget);
    expect(find.text('50 MiB'), findsOneWidget);
    expect(find.text(l.vpnHttpProxy), findsNothing);
    expect(find.text(l.managedPerAppProxy), findsOneWidget);
  });

  testWidgets('the service rows carry no descriptions', (tester) async {
    await pumpSection(tester);
    final l = currentAppLocalizations;

    for (final title in [
      l.allowBypass,
      l.dynamicNotification,
      l.managedPerAppProxy,
      l.addToggleShortcut,
    ]) {
      final row = find.ancestor(
        of: find.text(title),
        matching: find.byWidgetPredicate((widget) => widget is ListItem),
      );
      expect(
        tester.widget<ListItem>(row.first).subtitle,
        isNull,
        reason: title,
      );
    }
  });

  testWidgets('the managed toggle counts the apps it excludes', (tester) async {
    stored[SfaSettingKey.perAppManagedMode] = true;
    stored['per_app_managed_count'] = 87;
    await pumpSection(tester);
    final l = currentAppLocalizations;

    expect(find.text(l.managedPerAppProxyCount(87)), findsOneWidget);
    expect(find.text(l.managedPerAppProxy), findsNothing);
  });

  testWidgets('the managed toggle drops a count it does not have', (
    tester,
  ) async {
    stored[SfaSettingKey.perAppManagedMode] = true;
    stored['per_app_managed_count'] = 0;
    await pumpSection(tester);

    expect(
      find.text(currentAppLocalizations.managedPerAppProxy),
      findsOneWidget,
    );
  });

  testWidgets('a VPN start reads the count that start excluded', (
    tester,
  ) async {
    stored[SfaSettingKey.perAppManagedMode] = true;
    await pumpSection(tester);
    final l = currentAppLocalizations;
    expect(find.text(l.managedPerAppProxy), findsOneWidget);

    stored['per_app_managed_count'] = 12;
    container.read(runTimeProvider.notifier).value = 1;
    await tester.pumpAndSettle();

    expect(find.text(l.managedPerAppProxyCount(12)), findsOneWidget);
    expect(find.text(l.managedPerAppProxy), findsNothing);
  });

  testWidgets('a switch writes its own key', (tester) async {
    await pumpSection(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    final set = calls.singleWhere((call) => call.method == 'set');
    expect(set.arguments, {'key': SfaSettingKey.allowBypass, 'value': true});
    expect(find.text(currentAppLocalizations.restartVpnToApply), findsNothing);
  });

  testWidgets('the system HTTP proxy shows while sing-box offers it', (
    tester,
  ) async {
    stored['system_proxy'] = {'available': true, 'enabled': true};
    await pumpSection(tester);

    expect(find.text(currentAppLocalizations.vpnHttpProxy), findsOneWidget);
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();

    final proxyCall = calls.singleWhere(
      (call) => call.method == 'setSystemProxyEnabled',
    );
    expect(proxyCall.arguments, isFalse);
  });

  testWidgets('the memory limit waits while another change is applied', (
    tester,
  ) async {
    final applying = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'set') {
        final args = call.arguments as Map<Object?, Object?>;
        if (args['key'] == SfaSettingKey.allowBypass) await applying.future;
        stored[args['key']! as String] = args['value']!;
      }
      return stored;
    });
    await pumpSection(tester);
    final l = currentAppLocalizations;

    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.tap(find.text(l.memoryLimit));
    await tester.pumpAndSettle();
    expect(find.text(l.submit), findsNothing);

    applying.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.memoryLimit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '100');
    await tester.tap(find.text(l.submit));
    await tester.pumpAndSettle();

    final sets = calls.where((call) => call.method == 'set');
    expect(sets.last.arguments, {
      'key': SfaSettingKey.oomMemoryLimitMb,
      'value': 100,
    });
    expect(find.text('100 MiB'), findsOneWidget);
  });

  testWidgets('the shortcut row asks the launcher to pin', (tester) async {
    await pumpSection(tester);

    await tester.tap(find.text(currentAppLocalizations.addToggleShortcut));
    await tester.pumpAndSettle();

    expect(calls.map((call) => call.method), contains('requestPinShortcut'));
  });
}
