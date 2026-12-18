import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/profiles/extend.dart';
import 'package:mew_box/views/profiles/profiles.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../helpers/app_paths.dart';
import '../helpers/context_menu.dart';
import '../helpers/host_scaffold.dart';
import '../helpers/test_app.dart';
import '../helpers/test_database_providers.dart';
import '../helpers/test_profiles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory home;

  setUpAll(() async {
    home = Directory.systemTemp.createTempSync('mewbox-profiles-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  Future<void> writeExtend(int profileId, String source) async {
    final file = File(await appPath.getSingBoxExtendPath(profileId));
    await file.parent.create(recursive: true);
    await file.writeAsString(source);
  }

  ProviderContainer extendContainer(
    WidgetTester tester, {
    required List<Profile> profiles,
    List<Script> scripts = const [],
  }) {
    const size = Size(1000, 1000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(() => TestProfiles(profiles)),
        scriptsProvider.overrideWith(() => TestScripts(scripts)),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).update((_) => size);
    return container;
  }

  // The Extend page reads its file on the real event loop, outside fake-async.
  Future<void> settle(WidgetTester tester, {int rounds = 4}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100; i++) {
      await settle(tester, rounds: 1);
      if (finder.evaluate().isNotEmpty) return;
    }
    fail('timed out waiting for $finder');
  }

  Future<void> pumpExtend(
    WidgetTester tester,
    ProviderContainer container,
    int profileId,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(child: ProfileExtendView(profileId: profileId)),
      ),
    );
  }

  testWidgets(
    'ProfileItem defers context menu creation to menuBuilder until opened',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      globalState.container = container;

      const profile = Profile(
        id: 1,
        label: 'Main',
        url: 'https://example.com/sub.yaml',
        autoUpdateDuration: Duration.zero,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: HostScaffold(
              body: Center(
                child: SizedBox(
                  width: 320,
                  height: 100,
                  child: ProfileItem(
                    profile: profile,
                    groupValue: 1,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final region = tester.widget<ContextMenuRegion>(
        find.byType(ContextMenuRegion),
      );
      expect(region.menuItems, isNull);
      expect(region.menuBuilder, isNotNull);

      final center = tester.getCenter(find.byType(ProfileItem));
      final gesture = await tester.startGesture(
        center,
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    },
  );

  testWidgets('the More menu opens the Extend page', (tester) async {
    final profile = Profile.normal(label: 'Main');
    final container = extendContainer(tester, profiles: [profile]);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: HostScaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                height: 100,
                child: ProfileItem(
                  profile: profile,
                  groupValue: profile.id,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final l = currentAppLocalizations;
    await rightClick(tester, find.byType(ProfileItem));
    await tester.pumpAndSettle();
    expect(find.text(l.extend), findsNothing);

    await tester.tap(find.text(l.more).last);
    await tester.pumpAndSettle();
    expect(find.text(l.extend), findsOneWidget);

    await tester.tap(find.text(l.extend));
    await pumpUntilFound(tester, find.byType(ProfileExtendView));

    expect(find.byType(ProfileExtendView), findsOneWidget);
    expect(find.text(l.extendAdditions), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Extend page counts what the extension adds', (tester) async {
    const profileId = 4101;
    final script = Script(
      id: 77,
      label: 'Rewrite',
      lastUpdateTime: DateTime(2026, 12, 18),
    );
    await tester.runAsync(
      () => writeExtend(
        profileId,
        jsonEncode({
          'outbounds': [
            {'type': 'direct', 'tag': 'a'},
            {'type': 'direct', 'tag': 'b'},
          ],
          'route': {
            'rules': [
              {'domain': 'example.com', 'outbound': 'a'},
            ],
          },
        }),
      ),
    );
    final container = extendContainer(
      tester,
      profiles: [
        const Profile(
          id: profileId,
          label: 'Main',
          autoUpdateDuration: Duration.zero,
          scriptId: 77,
        ),
      ],
      scripts: [script],
    );

    await pumpExtend(tester, container, profileId);
    await pumpUntilFound(tester, find.text('2'));

    final l = currentAppLocalizations;
    expect(find.text(l.extendOutbounds), findsOneWidget);
    expect(find.text(l.extendRouteRules), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text(l.jsonOverride), findsOneWidget);
    expect(find.text(l.goToConfigureScript), findsOneWidget);
    expect(find.text('Rewrite'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Extend page reads a broken extension as empty', (
    tester,
  ) async {
    const profileId = 4102;
    await tester.runAsync(() => writeExtend(profileId, '{not json'));
    final container = extendContainer(
      tester,
      profiles: [
        const Profile(
          id: profileId,
          label: 'Main',
          autoUpdateDuration: Duration.zero,
        ),
      ],
    );

    await pumpExtend(tester, container, profileId);
    await settle(tester, rounds: 30);

    final l = currentAppLocalizations;
    expect(find.text(l.extendOutbounds), findsOneWidget);
    expect(find.text(l.extendDnsRules), findsOneWidget);
    expect(find.text('1'), findsNothing);
    expect(find.text('2'), findsNothing);
    expect(find.text(l.none), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
