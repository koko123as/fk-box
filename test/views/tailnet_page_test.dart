import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/enum/enum.dart' show CoreStatus, TailnetPhase;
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
  peers: [_router, MeshPeer(id: 'p2', name: 'laptop', os: 'macOS')],
);

void main() {
  late CoreMocks core;
  late StreamController<List<MeshStatus>> updates;

  setUp(() {
    core = coreMocks();
    updates = StreamController.broadcast();
    when(() => core.api.watchTailnets()).thenAnswer((_) => updates.stream);
    when(
      () => core.api.tailnetStatus(any()),
    ).thenAnswer((_) async => _running);
    when(() => core.api.setExitNode(any(), any())).thenAnswer((_) async {});
    when(() => core.api.logoutTailnet(any())).thenAnswer((_) async {});
  });

  tearDown(() => updates.close());

  ProviderContainer containerFor({
    List<String> endpoints = const ['ts'],
    bool supported = true,
  }) {
    final container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(core.controller),
        tailnetEndpointsProvider.overrideWithValue(endpoints),
        tailnetSupportedProvider.overrideWithValue(supported),
        isStartProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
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
    test('Tailscale is off without an endpoint or off Android', () {
      expect(
        containerFor(endpoints: const []).read(tailnetPhaseProvider),
        TailnetPhase.off,
      );
      expect(
        containerFor(supported: false).read(tailnetEnabledProvider),
        isFalse,
      );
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
    });
  });

  testWidgets('the entry is hidden while the config has no endpoint', (
    tester,
  ) async {
    await pump(tester, const AdvancedConfigView(), endpoints: const []);
    expect(find.text('Tailscale'), findsNothing);
    await pump(tester, const AdvancedConfigView());
    expect(find.text('Tailscale'), findsOneWidget);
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
