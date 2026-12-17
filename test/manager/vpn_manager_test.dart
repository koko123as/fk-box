import 'dart:convert';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/manager/vpn_manager.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/plugins/service.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/config.dart';
import 'package:mew_box/providers/state.dart';
import 'package:mew_box/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/banner.dart';
import 'package:prism_ui/prism_ui.dart';

import '../helpers/test_app.dart';

class _RestartRecordingSetupAction extends SetupAction {
  int restarts = 0;

  @override
  Future<void> restartVpn(VpnRestartTarget target) async {
    expect(target.id, (generation: 1, serial: 1));
    restarts++;
  }
}

void main() {
  late ProviderContainer container;
  late _RestartRecordingSetupAction setupAction;

  setUp(() {
    setupAction = _RestartRecordingSetupAction();
    container = ProviderContainer(
      overrides: [
        setupActionProvider.overrideWith(() => setupAction),
        // Bypassing private addresses computes the routes in Isolate.run, which
        // the fake clock never lets finish.
        networkSettingProvider.overrideWithBuild(
          (_, _) => const NetworkProps(),
        ),
      ],
    );
    globalState.container = container;
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
  });

  tearDown(() => container.dispose());

  Future<void> pumpVpnManager(WidgetTester tester) async {
    container.listen(vpnOptionsProvider, (_, _) {});
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: HostApp(
          navigatorKey: globalState.navigatorKey,
          builder: (_, child) {
            return BannerHost(
              stacked: false,
              topInset: 0,
              child: VpnManager(child: child!),
            );
          },
          home: const SizedBox(),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  Future<void> outlastTip(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> drainTimers(WidgetTester tester) async {
    await outlastTip(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  }

  void startService([VpnOptions? running, int serial = 1]) {
    final options = running ?? container.read(vpnOptionsProvider).requireValue;
    container
        .read(androidServiceViewProvider.notifier)
        .display(
          ServiceObservation.fromSnapshot(1, {
            'seq': serial,
            'intent': serial,
            'settled': true,
            'wanted': true,
            'paused': false,
            'run': {'generation': 1, 'serial': serial},
            'actual': {
              'startedAt': 1234,
              'options': jsonDecode(jsonEncode(options)),
            },
          }),
        );
  }

  void updateVpn(VpnProps Function(VpnProps state) update) {
    container.read(vpnSettingProvider.notifier).update(update);
  }

  Finder tip() => find.text(currentAppLocalizations.vpnConfigChangeDetected);

  VpnProps toggleAccess(VpnProps state) => state.copyWith(
    accessControlProps: state.accessControlProps.copyWith(
      enable: !state.accessControlProps.enable,
    ),
  );

  testWidgets('a change the running service reads asks for a restart', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    startService();

    updateVpn(toggleAccess);
    await settle(tester);
    expect(tip(), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(tip());
    await tester.pump();
    expect(setupAction.restarts, 1);
    await drainTimers(tester);
  });

  testWidgets('a mixed port change asks for a restart in a proxy-only run', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    updateVpn((state) => state.copyWith(enable: false));
    await settle(tester);
    startService();

    container
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(mixedPort: state.mixedPort + 1));
    await settle(tester);

    expect(tip(), findsOneWidget);
    await drainTimers(tester);
  });

  testWidgets('no tip while no service is running', (tester) async {
    await pumpVpnManager(tester);

    updateVpn(toggleAccess);
    await settle(tester);

    expect(tip(), findsNothing);
    await drainTimers(tester);
  });

  testWidgets('no tip for what the service never reads', (tester) async {
    await pumpVpnManager(tester);
    startService();

    updateVpn(
      (state) => state.copyWith(
        accessControlProps: state.accessControlProps.copyWith(
          sort: AccessSortType.name,
          isFilterSystemApp: !state.accessControlProps.isFilterSystemApp,
        ),
      ),
    );
    await settle(tester);

    expect(tip(), findsNothing);
    await drainTimers(tester);
  });

  testWidgets('changing back to what the service runs asks for nothing', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    startService();

    updateVpn(toggleAccess);
    await settle(tester);
    expect(tip(), findsOneWidget);
    await outlastTip(tester);
    expect(tip(), findsNothing);

    updateVpn(toggleAccess);
    await settle(tester);

    expect(tip(), findsNothing);
    await drainTimers(tester);
  });

  testWidgets('a replacement run already using the target needs no tip', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    startService();
    updateVpn(toggleAccess);
    await settle(tester);
    expect(tip(), findsOneWidget);
    await outlastTip(tester);
    expect(tip(), findsNothing);

    startService(container.read(vpnOptionsProvider).requireValue, 2);
    await settle(tester);
    expect(tip(), findsNothing);
    await drainTimers(tester);
  });

  testWidgets('a restart measures later changes against the new options', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    startService();
    updateVpn(toggleAccess);
    await settle(tester);
    await outlastTip(tester);
    expect(tip(), findsNothing);

    startService();
    updateVpn(toggleAccess);
    await settle(tester);

    expect(tip(), findsOneWidget);
    await drainTimers(tester);
  });

  testWidgets('a late running-options reply that differs asks for a restart', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    final requested = container.read(vpnOptionsProvider).requireValue;
    expect(container.read(androidServiceViewProvider).last, isNull);

    startService(requested.copyWith(port: requested.port + 100, enable: false));
    await settle(tester);
    expect(tip(), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(tip());
    await tester.pump();
    expect(setupAction.restarts, 1);
    await drainTimers(tester);
  });

  testWidgets(
    'a late running-options reply matching requested asks for nothing',
    (tester) async {
      await pumpVpnManager(tester);
      final requested = container.read(vpnOptionsProvider).requireValue;

      startService(requested);
      await settle(tester);

      expect(tip(), findsNothing);
      await drainTimers(tester);
    },
  );

  testWidgets(
    'a late running-options reply differing only in ignored fields asks for nothing',
    (tester) async {
      await pumpVpnManager(tester);
      final requested = container.read(vpnOptionsProvider).requireValue;

      startService(
        requested.copyWith(
          accessControlProps: requested.accessControlProps.copyWith(
            sort: AccessSortType.name,
            isFilterSystemApp: !requested.accessControlProps.isFilterSystemApp,
          ),
        ),
      );
      await settle(tester);

      expect(tip(), findsNothing);
      await drainTimers(tester);
    },
  );

  testWidgets('clearing running options on stop asks for nothing', (
    tester,
  ) async {
    await pumpVpnManager(tester);
    final requested = container.read(vpnOptionsProvider).requireValue;
    startService(requested.copyWith(port: requested.port + 100, enable: false));
    await settle(tester);
    await outlastTip(tester);
    expect(tip(), findsNothing);

    container
        .read(androidServiceViewProvider.notifier)
        .display(
          ServiceObservation.fromSnapshot(2, {
            'seq': 2,
            'intent': 2,
            'settled': true,
            'wanted': false,
            'paused': false,
          }),
        );
    await settle(tester);

    expect(tip(), findsNothing);
    await drainTimers(tester);
  });

  testWidgets(
    'a late running-options reply does not re-prompt for an already prompted request',
    (tester) async {
      await pumpVpnManager(tester);
      updateVpn((state) => state.copyWith(enable: false));
      container
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(mixedPort: 7500));
      await settle(tester);
      final port7500 = container.read(vpnOptionsProvider).requireValue;
      final port7400 = port7500.copyWith(port: 7400);
      startService(port7500);
      await settle(tester);

      container
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(mixedPort: 7300));
      await settle(tester);
      expect(tip(), findsOneWidget);
      await outlastTip(tester);
      expect(tip(), findsNothing);

      startService(port7400);
      await settle(tester);
      expect(tip(), findsNothing);

      container
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(mixedPort: 7200));
      await settle(tester);
      expect(tip(), findsOneWidget);
      await drainTimers(tester);
    },
  );
}
