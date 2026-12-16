import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/selection.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/core_features.dart';
import 'package:mew_box/providers/database.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/config/advanced.dart';
import 'package:mew_box/views/config/mitm.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../helpers/test_database_providers.dart';
import '../helpers/test_profiles.dart';

ProviderContainer _container({
  CoreFeatures? features,
  List<String>? clashModes,
}) {
  final container = ProviderContainer(
    overrides: [
      if (features != null) coreFeaturesProvider.overrideWithValue(features),
      if (clashModes != null) clashModesProvider.overrideWithValue(clashModes),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('each core maps to its features', () {
    expect(CoreFeatures.of(ProxyCoreKind.concord), CoreFeatures.concord);
    expect(CoreFeatures.of(ProxyCoreKind.singBox), CoreFeatures.singBox);
    expect(_container().read(coreFeaturesProvider), CoreFeatures.singBox);
  });

  test('the modes a profile matches keep the switch order, in any case', () {
    expect(outboundModesOf(['Direct', 'other', 'RULE']), [
      Mode.rule,
      Mode.direct,
    ]);
    expect(outboundModesOf(const []), isEmpty);
  });

  test('Concord offers every mode whatever the profile names', () {
    final container = _container(
      features: CoreFeatures.concord,
      clashModes: const [],
    );
    expect(container.read(outboundModesProvider), Mode.values);
  });

  test('sing-box offers only the modes the profile names', () {
    final container = _container(
      features: CoreFeatures.singBox,
      clashModes: const ['global'],
    );
    expect(container.read(outboundModesProvider), [Mode.global]);
  });

  test('the core is idle until it runs', () {
    final container = _container();
    expect(container.read(coreIdleProvider), isTrue);
    container.read(runTimeProvider.notifier).value = 1;
    expect(container.read(coreIdleProvider), isFalse);
    container.read(runTimeProvider.notifier).value = null;
    expect(container.read(coreIdleProvider), isTrue);
  });

  testWidgets('sing-box keeps only what it runs in the advanced config', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        coreFeaturesProvider.overrideWithValue(CoreFeatures.singBox),
        profilesProvider.overrideWith(TestProfiles.new),
        scriptsProvider.overrideWith(TestScripts.new),
        globalRulesProvider.overrideWith(TestGlobalRules.new),
        iconSetsProvider.overrideWith(TestIconSets.new),
        clashProvidersProvider.overrideWith(TestClashProviders.new),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(1000, 3000);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: AdvancedConfigView(isAndroid: false)),
      ),
    );
    await tester.pump();

    final l = currentAppLocalizations;
    expect(find.text(l.network), findsOneWidget);
    expect(find.text(l.iconSets), findsOneWidget);
    for (final hidden in [
      'DNS',
      l.addedRules,
      l.script,
      l.ruleProviders,
      l.filters,
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    expect(find.byType(MitmEnableItem), findsNothing);
    expect(tester.takeException(), null);
  });
}
