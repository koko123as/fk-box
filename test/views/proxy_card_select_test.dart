import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/proxies/card.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';
import '../helpers/host_scaffold.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _ProxiesAction extends ProxiesAction {
  @override
  void updateGroupsDebounce([Duration? duration]) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CoreMocks mocks;
  late ProviderContainer container;
  late List<String> banners;

  setUp(() {
    mocks = coreMocks();
    when(
      () => mocks.api.selectProxy(any(), any()),
    ).thenAnswer((_) async => (changed: false, seq: 1));
    final profile = Profile.normal(label: 'p').copyWith(id: 1);
    container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(mocks.controller),
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        proxiesActionProvider.overrideWith(_ProxiesAction.new),
      ],
    );
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(900, 600);
    banners = [];
    final previousPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null && message.contains('banner:')) {
        banners.add(message);
      }
    };
    addTearDown(() => debugPrint = previousPrint);
  });

  tearDown(() => container.dispose());

  Future<void> pumpCard(WidgetTester tester, GroupType groupType) async {
    tester.view.physicalSize = const Size(900, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          homeBuilder: (child) => HostScaffold(body: child),
          child: Column(
            children: [
              SizedBox(
                height: 120,
                child: ProxyCard(
                  groupName: 'group',
                  testUrl: 'https://example.com/generate_204',
                  proxy: const Proxy(name: 'HK-01', type: 'Shadowsocks'),
                  groupType: groupType,
                  type: ProxyCardType.standard,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tap on a selector node asks the Core to pick it', (
    tester,
  ) async {
    await pumpCard(tester, GroupType.Selector);

    await tester.tap(find.text('HK-01', findRichText: true));
    await tester.pump(const Duration(milliseconds: 700));

    verify(() => mocks.api.selectProxy('group', 'HK-01')).called(1);
    expect(banners, isEmpty);
    expect(container.read(currentProfileProvider)?.selectedMap, {
      'group': 'HK-01',
    });
    await tester.pumpAndSettle();
  });

  testWidgets('a long press on a selector node offers to select it', (
    tester,
  ) async {
    await pumpCard(tester, GroupType.Selector);

    await tester.longPress(find.text('HK-01', findRichText: true));
    await tester.pumpAndSettle();

    final menu = find.byType(PopupMenu);
    expect(
      find.descendant(of: menu, matching: find.text('Select')),
      findsOneWidget,
    );
  });

  testWidgets('a tap on a urltest node picks nothing, which sing-box refuses', (
    tester,
  ) async {
    await pumpCard(tester, GroupType.URLTest);

    await tester.tap(find.text('HK-01', findRichText: true));
    await tester.pump(const Duration(milliseconds: 700));

    verifyNever(() => mocks.api.selectProxy(any(), any()));
    expect(banners, hasLength(1));
    expect(banners.single, contains('cannot be selected'));
    expect(container.read(currentProfileProvider)?.selectedMap, isEmpty);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('a long press on a urltest node offers no preferred node', (
    tester,
  ) async {
    await pumpCard(tester, GroupType.URLTest);

    await tester.longPress(find.text('HK-01', findRichText: true));
    await tester.pumpAndSettle();

    expect(find.text('Preferred'), findsNothing);
    expect(find.text('Select'), findsNothing);
    verifyNever(() => mocks.api.selectProxy(any(), any()));
  });
}
