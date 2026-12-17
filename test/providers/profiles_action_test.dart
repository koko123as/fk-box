import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/core.dart';
import 'package:mew_box/providers/database.dart';
import 'package:mew_box/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory home;
  late CoreMocks mocks;
  late ProviderContainer container;

  setUpAll(() async {
    loadAppLocalizations(const Locale('en'));
    home = Directory.systemTemp.createTempSync('mewbox-profiles-action-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  setUp(() {
    mocks = coreMocks();
    when(
      () => mocks.api.validateConfig(any()),
    ).thenAnswer((_) async => const []);
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        coreHandlerProvider.overrideWithValue(mocks.controller),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
  });

  Future<void> pumpHost(WidgetTester tester) async {
    const size = Size(1200, 1000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container.read(viewSizeProvider.notifier).value = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: SizedBox()),
      ),
    );
  }

  group('addProfilesFromLinks', () {
    Future<void> expectBatchFailure(
      WidgetTester tester,
      List<String> links,
    ) async {
      final logs = <String>[];
      final previous = debugPrint;
      addTearDown(() => debugPrint = previous);
      debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
      await pumpHost(tester);

      await tester.runAsync(
        () => container
            .read(profilesActionProvider.notifier)
            .addProfilesFromLinks(links),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(logs.join(), contains('#1'));
    }

    testWidgets(
      'keeps the task number in the log and message when a subscription fails',
      (tester) async {
        globalState.packageInfo = PackageInfo(
          appName: 'MewBox',
          packageName: 'com.season.box',
          version: '1.0.0',
          buildNumber: '1',
        );
        await expectBatchFailure(tester, [
          'https://user:pass@a.test/sub?token=first-secret',
        ]);
        expect(find.textContaining('#1:'), findsOne);
      },
    );

    testWidgets('a malformed subscription shows the parse error', (
      tester,
    ) async {
      await expectBatchFailure(tester, [
        'https://user:pass@[bad/sub?token=first-secret',
      ]);
      expect(find.textContaining('FormatException'), findsOne);
    });
  });
}
