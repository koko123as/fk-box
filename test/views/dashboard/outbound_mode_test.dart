import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/config.dart' show findClashModes;
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/views/dashboard/layout.dart';
import 'package:mew_box/views/dashboard/widgets/outbound_mode.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/glyph_finders.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';
import 'package:prism_ui/prism_ui.dart';
import '../../helpers/host_scaffold.dart';

const _allModes = ['rule', 'global', 'direct'];

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        currentProfileProvider.overrideWithValue(Profile.normal(label: 'p')),
        clashModesProvider.overrideWithValue(_allModes),
      ],
    );
    globalState.container = container;
  });

  tearDown(() => container.dispose());

  void useModes(List<String> clashModes) {
    container.dispose();
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        currentProfileProvider.overrideWithValue(Profile.normal(label: 'p')),
        clashModesProvider.overrideWithValue(clashModes),
      ],
    );
    globalState.container = container;
  }

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double width = 360,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: HostScaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: textScale,
                  maxScaleFactor: textScale,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder buttonOf(Mode mode) => find
      .ancestor(of: find.text(mode.label), matching: find.byType(PressRegion))
      .first;

  ShapeDecoration decorationOf(WidgetTester tester, Mode mode) {
    final container = find
        .ancestor(of: buttonOf(mode), matching: find.byType(Container))
        .first;
    return tester.widget<Container>(container).decoration! as ShapeDecoration;
  }

  double startRadiusOf(WidgetTester tester, Mode mode) {
    final shape = decorationOf(tester, mode).shape as RoundedSuperellipseBorder;
    return (shape.borderRadius as BorderRadius).topLeft.x;
  }

  testWidgets('the card shows every mode with its own glyph', (tester) async {
    await pump(tester, const OutboundModeCard());

    for (final (mode, glyph) in [
      (Mode.rule, AppGlyphs.rules),
      (Mode.global, AppGlyphs.proxies),
      (Mode.direct, AppGlyphs.target),
    ]) {
      expect(
        find.descendant(of: buttonOf(mode), matching: find.byGlyph(glyph)),
        findsOneWidget,
      );
    }
  });

  testWidgets('the card offers only the modes the profile names', (
    tester,
  ) async {
    useModes(const ['Direct', 'Rule']);
    await pump(tester, const OutboundModeCard());

    expect(find.text(Mode.rule.label), findsOneWidget);
    expect(find.text(Mode.direct.label), findsOneWidget);
    expect(find.text(Mode.global.label), findsNothing);
  });

  testWidgets('a profile that names no mode hides the switch', (tester) async {
    useModes(const []);
    await pump(tester, const OutboundModeCard());

    expect(tester.getSize(find.byType(OutboundModeCard)).height, 0);
    for (final mode in Mode.values) {
      expect(find.text(mode.label), findsNothing);
    }
  });

  testWidgets('rules naming only Direct and Global still offer Rule, '
      'sing-box\'s default mode, and switch back to it', (tester) async {
    useModes(
      findClashModes({
        'route': {
          'rules': [
            {'clash_mode': 'Direct', 'outbound': 'direct'},
            {'clash_mode': 'Global', 'outbound': 'proxy'},
          ],
        },
      }),
    );
    container
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(mode: Mode.global));
    await pump(tester, const OutboundModeCard());

    for (final mode in Mode.values) {
      expect(find.text(mode.label), findsOneWidget);
    }
    await tester.tap(buttonOf(Mode.rule));
    await tester.pumpAndSettle();

    expect(container.read(patchClashConfigProvider).mode, Mode.rule);
  });

  testWidgets('a profile with a single mode has nothing to switch to', (
    tester,
  ) async {
    useModes(const ['Rule']);
    await pump(tester, const OutboundModeCard());

    expect(tester.getSize(find.byType(OutboundModeCard)).height, 0);
    expect(find.text(Mode.rule.label), findsNothing);
  });

  testWidgets('tapping a mode selects it and turns it into the pill', (
    tester,
  ) async {
    await pump(tester, const OutboundModeCard());
    final colorScheme = Theme.of(
      tester.element(find.byType(OutboundModeCard)),
    ).colorScheme;
    expect(decorationOf(tester, Mode.rule).color, colorScheme.primary);
    final innerRadius = startRadiusOf(tester, Mode.direct);

    await tester.tap(buttonOf(Mode.direct));
    await tester.pumpAndSettle();

    expect(container.read(patchClashConfigProvider).mode, Mode.direct);
    expect(decorationOf(tester, Mode.direct).color, colorScheme.primary);
    expect(decorationOf(tester, Mode.rule).color, isNot(colorScheme.primary));
    expect(startRadiusOf(tester, Mode.direct), greaterThan(innerRadius));
  });

  testWidgets('a pressed mode swells alone, over its neighbours', (
    tester,
  ) async {
    await pump(tester, const OutboundModeCard());
    final colorScheme = Theme.of(
      tester.element(find.byType(OutboundModeCard)),
    ).colorScheme;
    double swellOf(Mode mode) {
      final box = tester.renderObject<RenderBox>(buttonOf(mode));
      return ElasticPress.paintBoundsOf(box).width / box.size.width;
    }

    final gesture = await tester.startGesture(
      tester.getCenter(buttonOf(Mode.rule)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(swellOf(Mode.rule), greaterThan(1));
    expect(swellOf(Mode.global), moreOrLessEquals(1));
    expect(swellOf(Mode.direct), moreOrLessEquals(1));
    final row = find
        .ancestor(
          of: buttonOf(Mode.rule),
          matching: find.byWidgetPredicate((widget) => widget is Flex),
        )
        .first;
    expect(
      tester.renderObject(row),
      paints
        ..rsuperellipse()
        ..rsuperellipse()
        ..rsuperellipse(color: colorScheme.primary),
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(swellOf(Mode.rule), moreOrLessEquals(1));
  });

  testWidgets('the desktop bar fills its height and switches the mode', (
    tester,
  ) async {
    await pump(
      tester,
      const DashboardDensityScope(
        density: DashboardDensity.standard,
        scale: 1,
        child: SizedBox(height: 64, child: OutboundModeBar()),
      ),
      width: 600,
    );
    expect(tester.getSize(buttonOf(Mode.rule)).height, 64 - 8 * 2);

    await tester.tap(buttonOf(Mode.global));
    await tester.pumpAndSettle();

    expect(container.read(patchClashConfigProvider).mode, Mode.global);
  });

  testWidgets('without a profile the card and the bar say everything goes '
      'direct instead of offering modes', (tester) async {
    container.dispose();
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        currentProfileProvider.overrideWithValue(null),
      ],
    );
    globalState.container = container;
    for (final widget in const [
      OutboundModeCard(),
      DashboardDensityScope(
        density: DashboardDensity.standard,
        scale: 1,
        child: SizedBox(height: 64, child: OutboundModeBar()),
      ),
    ]) {
      await pump(tester, widget, width: 600);

      expect(
        find.text(currentAppLocalizations.noProfileDirect),
        findsOneWidget,
      );
      expect(find.byType(ConnectedButton), findsNothing);
    }
  });

  testWidgets('large text on a narrow phone still fits', (tester) async {
    await pump(tester, const OutboundModeCard(), width: 300, textScale: 1.4);

    expect(tester.takeException(), isNull);
  });
}
