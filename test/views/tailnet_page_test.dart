import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/core/singbox/tailscale.dart' show tailnetEndpointTag;
import 'package:mew_box/enum/enum.dart' show CoreStatus, TailnetPhase;
import 'package:mew_box/models/models.dart' show TailscaleSettings;
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/config/advanced.dart';
import 'package:mew_box/views/config/tailscale.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';
import '../helpers/test_app.dart';

const _router = MeshPeer(
  id: 'r1',
  name: 'router',
  online: true,
  exitOption: true,
  addrs: ['100.64.0.2'],
);
const _running = MeshStatus(
  endpoint: 'ts',
  state: MeshState.running,
  name: 'example.net',
  own: MeshPeer(id: 'me', name: 'phone', addrs: ['100.64.0.1']),
  peers: [
    _router,
    MeshPeer(id: 'p2', name: 'laptop', os: 'macOS'),
  ],
);

void main() {
  late CoreMocks core;
  late StreamController<List<MeshStatus>> updates;

  setUp(() {
    core = coreMocks();
    updates = StreamController.broadcast();
    when(() => core.api.watchTailnets()).thenAnswer((_) => updates.stream);
    when(() => core.api.tailnetStatus(any())).thenAnswer((_) async => _running);
    when(() => core.api.setExitNode(any(), any())).thenAnswer((_) async {});
    when(() => core.api.logoutTailnet(any())).thenAnswer((_) async {});
  });

  tearDown(() => updates.close());

  ProviderContainer containerFor({List<String> endpoints = const ['ts']}) {
    final container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(core.controller),
        tailnetEndpointsProvider.overrideWithValue(endpoints),
        isStartProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    container.listen(tailscaleSettingProvider, (_, _) {});
    globalState.container = container;
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    return container;
  }

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget view, {
    List<String> endpoints = const ['ts'],
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = containerFor(endpoints: endpoints);
    container
        .read(viewSizeProvider.notifier)
        .update((_) => const Size(800, 1600));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(locale: const Locale('en'), child: view),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('providers', () {
    test('Tailscale is off without an endpoint or the setting', () {
      final container = containerFor(endpoints: const []);
      expect(container.read(tailnetPhaseProvider), TailnetPhase.off);
      expect(container.read(tailnetEnabledProvider), isFalse);
      verifyNever(() => core.api.watchTailnets());
    });

    test('the status follows the first endpoint of the config', () async {
      final container = containerFor(endpoints: const ['home', 'work']);
      final subscription = container.listen(tailnetStatusProvider, (_, _) {});
      addTearDown(subscription.close);
      await pumpEventQueue();
      updates.add(const [
        MeshStatus(endpoint: 'work', state: MeshState.running),
        MeshStatus(endpoint: 'home', state: MeshState.needsLogin),
      ]);
      await pumpEventQueue();

      expect(container.read(tailnetStatusProvider).current?.endpoint, 'home');
      expect(container.read(tailnetPhaseProvider), TailnetPhase.needsLogin);
    });

    test('an exit node is set and cleared on the endpoint', () async {
      final container = containerFor();
      final exit = container.read(tailnetExitProvider.notifier);

      await exit.select(_running, _router);
      await exit.select(_running, null);

      verify(() => core.api.setExitNode('ts', 'r1')).called(1);
      verify(() => core.api.setExitNode('ts', '')).called(1);
      expect(container.read(tailnetExitProvider), isNull);
      expect(container.read(tailscaleSettingProvider).exitNode, isEmpty);
    });

    test(
      'an exit node picked on the app\'s node is kept for the next run',
      () async {
        final container = containerFor(endpoints: const [tailnetEndpointTag]);
        final exit = container.read(tailnetExitProvider.notifier);
        const status = MeshStatus(
          endpoint: tailnetEndpointTag,
          state: MeshState.running,
        );

        await exit.select(status, _router);
        expect(container.read(tailscaleSettingProvider).exitNode, '100.64.0.2');
        await exit.select(status, null);
        expect(container.read(tailscaleSettingProvider).exitNode, isEmpty);
      },
    );

    test('the settings turn Tailscale on before any endpoint runs', () {
      final container = containerFor(endpoints: const []);
      container.read(tailscaleSettingProvider.notifier).value =
          const TailscaleSettings(enable: true);

      expect(container.read(tailnetEnabledProvider), isTrue);
      expect(container.read(tailnetPhaseProvider), TailnetPhase.connecting);
      expect(container.read(tailnetManagedProvider), isFalse);
      expect(container.read(tailnetProfileOwnedProvider), isFalse);
    });

    test('a profile endpoint is told apart from the app\'s node', () {
      expect(containerFor().read(tailnetProfileOwnedProvider), isTrue);
      final managed = containerFor(endpoints: const [tailnetEndpointTag]);
      expect(managed.read(tailnetManagedProvider), isTrue);
      expect(managed.read(tailnetProfileOwnedProvider), isFalse);
    });
  });

  testWidgets('the entry always shows, on every platform', (tester) async {
    await pump(tester, const AdvancedConfigView(), endpoints: const []);
    expect(find.text('Tailscale'), findsOneWidget);
  });

  testWidgets('the settings page lays out every FlClash row', (tester) async {
    await pump(tester, const TailscaleView(), endpoints: const []);

    for (final label in [
      'Enable Tailscale',
      'Upstream proxy',
      'Select a profile to set a proxy.',
      'This device',
      'Device name',
      'Ephemeral device',
      'Routing',
      'Accept subnet routes',
      'Allow LAN access with an exit node',
      'Advertised routes',
      'Control server',
      'Auth key',
      'Sign in with a browser',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  testWidgets('desktop notes the TUN from the Core settings', (tester) async {
    const note =
        'Without TUN, only apps that use the proxy can reach this network.';
    final container = await pump(
      tester,
      const TailscaleView(isAndroid: false),
      endpoints: const [],
    );
    expect(find.text(note), findsOneWidget);

    container
        .read(patchClashConfigProvider.notifier)
        .update(
          (state) => state.copyWith(tun: state.tun.copyWith(enable: true)),
        );
    await tester.pumpAndSettle();
    expect(find.text(note), findsNothing);
  });

  testWidgets('a change off a running node saves without asking', (
    tester,
  ) async {
    final container = await pump(tester, const TailscaleView());
    expect(
      find.textContaining('has its own Tailscale endpoint'),
      findsOneWidget,
    );

    await tester.tap(find.text('Enable Tailscale'));
    await tester.pumpAndSettle();

    expect(find.text('Change Tailscale settings?'), findsNothing);
    expect(container.read(tailscaleSettingProvider).enable, isTrue);
  });

  testWidgets('a change to the running node asks to reconnect first', (
    tester,
  ) async {
    final container = await pump(
      tester,
      const TailscaleView(),
      endpoints: const [tailnetEndpointTag],
    );
    container.read(tailscaleSettingProvider.notifier).value =
        const TailscaleSettings(enable: true);
    updates.add(const [
      MeshStatus(endpoint: tailnetEndpointTag, state: MeshState.running),
    ]);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ephemeral device'));
    await tester.pumpAndSettle();
    expect(find.text('Change Tailscale settings?'), findsOneWidget);
    expect(find.textContaining('may need to sign in again'), findsOneWidget);
    await tester.tap(find.text('Cancel').hitTestable().last);
    await tester.pumpAndSettle();
    expect(container.read(tailscaleSettingProvider).ephemeral, isFalse);

    await tester.tap(find.text('Ephemeral device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change and reconnect'));
    await tester.pumpAndSettle();
    expect(container.read(tailscaleSettingProvider).ephemeral, isTrue);

    await tester.tap(find.text('Enable Tailscale'));
    await tester.pumpAndSettle();
    expect(find.text('Turn off Tailscale?'), findsOneWidget);
    await tester.tap(find.text('Cancel').hitTestable().last);
    await tester.pumpAndSettle();
    expect(container.read(tailscaleSettingProvider).enable, isTrue);
  });

  testWidgets('the saved exit node can be cleared while connecting', (
    tester,
  ) async {
    final container = await pump(
      tester,
      const TailnetView(),
      endpoints: const [],
    );
    container
        .read(tailscaleSettingProvider.notifier)
        .value = const TailscaleSettings(
      enable: true,
      authKey: 'tskey-auth-1',
      exitNode: '100.64.0.2',
    );
    await tester.pumpAndSettle();

    expect(find.text('Saved exit node: 100.64.0.2'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(container.read(tailscaleSettingProvider).exitNode, isEmpty);
  });

  testWidgets('Tailscale that is off offers to turn it on', (tester) async {
    final container = await pump(
      tester,
      const TailnetView(),
      endpoints: const [],
    );

    await tester.tap(find.text('Enable Tailscale'));
    await tester.pumpAndSettle();
    expect(container.read(tailscaleSettingProvider).enable, isTrue);
  });

  testWidgets('a needed login offers the link sing-box reported', (
    tester,
  ) async {
    await pump(tester, const TailnetView());
    updates.add(const [
      MeshStatus(
        endpoint: 'ts',
        state: MeshState.needsLogin,
        login: MeshLoginReady('https://login.tailscale.com/a/1'),
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Sign-in needed'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Copy link'), findsOneWidget);

    await tester.tap(find.text('QR code'));
    await tester.pumpAndSettle();
    expect(
      find.text('Scan with a signed-in device to sign this device in.'),
      findsOneWidget,
    );
  });

  testWidgets('a running tailnet lists its devices and picks an exit node', (
    tester,
  ) async {
    await pump(tester, const TailnetView());
    updates.add(const [_running]);
    await tester.pumpAndSettle();

    expect(find.text('example.net'), findsWidgets);
    expect(find.text('router'), findsOneWidget);
    expect(find.text('laptop'), findsOneWidget);
    expect(find.text('100.64.0.1'), findsOneWidget);
    await tester.tap(find.text('Exit node'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('router').hitTestable().last);
    await tester.pumpAndSettle();
    verify(() => core.api.setExitNode('ts', 'r1')).called(1);
  });

  testWidgets('signing out logs the endpoint out', (tester) async {
    await pump(tester, const TailscaleView());
    updates.add(const [_running]);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').hitTestable().last);
    await tester.pumpAndSettle();
    verify(() => core.api.logoutTailnet('ts')).called(1);
  });
}
