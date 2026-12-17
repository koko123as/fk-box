import 'package:mew_box/common/common.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/core_features.dart';
import 'package:mew_box/providers/database.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/views/dashboard/widgets/connection_stats.dart';
import 'package:mew_box/features/features.dart';
import 'package:mew_box/views/connection/requests.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/glyph_finders.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';
import '../../helpers/host_scaffold.dart';
import '../../helpers/status_menu.dart';

const _mobileSize = Size(400, 800);
final _shortTop = _mobileSize.height * (1 - snapSheetDetents.first);
final _tallTop = _mobileSize.height * (1 - snapSheetDetents.last);

final _requestsStat = find.descendant(
  of: find.byType(ConnectionStatsCard),
  matching: find.text('Recent requests'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        coreIdleProvider.overrideWithValue(false),
        profilesProvider.overrideWith(TestProfiles.new),
      ],
    );
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(1200, 1000);
  });

  tearDown(() => container.dispose());

  void seedRequests(int count) {
    container.read(requestsProvider.notifier).addRequests([
      for (var index = 0; index < count; index++)
        TrackerInfo(
          id: index,
          start: DateTime.utc(2026, 9, 18, 4, 30),
          metadata: Metadata(
            network: 'tcp',
            host: 'host-$index.example',
            destinationIP: '1.1.1.1',
            destinationPort: '443',
          ),
          chains: const ['Proxy'],
        ),
    ]);
  }

  Future<void> pumpCard(
    WidgetTester tester, {
    Size size = const Size(1200, 1000),
  }) async {
    container.read(viewSizeProvider.notifier).value = size;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: HostScaffold(
            body: ListView(children: const [ConnectionStatsCard()]),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double sheetTop(WidgetTester tester) {
    return tester.getTopLeft(find.byType(SheetDragHandle)).dy;
  }

  /// Drags the sheet by its title, above anything the content can scroll.
  Future<void> flingSheet(WidgetTester tester, double dy) {
    return tester.flingFrom(
      Offset(_mobileSize.width / 2, sheetTop(tester) + sheetAppBarHeight / 2),
      Offset(0, dy),
      900,
    );
  }

  testWidgets('live connections open on the active ones and recent requests '
      'on all of them', (tester) async {
    await pumpCard(tester);

    for (final (label, status, empty) in [
      ('Live connections', 'Active 0', 'No active connections'),
      ('Recent requests', 'All 0', 'No Connections yet'),
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byType(ConnectionStatsCard),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();

      expect(shownStatusText(tester), status);
      expect(find.text(empty), findsOneWidget);

      await tester.tap(find.byGlyph(AppGlyphs.close));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a wide window opens the requests beside the card', (
    tester,
  ) async {
    await pumpCard(tester);

    await tester.tap(_requestsStat);
    await tester.pumpAndSettle();

    expect(find.byType(RequestsView), findsOneWidget);
    // A sheet this wide has nothing to drag between.
    expect(find.byType(SheetDragHandle), findsNothing);

    await tester.tap(find.byGlyph(AppGlyphs.close));
    await tester.pumpAndSettle();

    expect(find.byType(RequestsView), findsNothing);
    expect(find.text('Recent requests'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets(
    'the sheet opens at the short detent and flings to the tall one',
    (tester) async {
      seedRequests(40);
      await pumpCard(tester, size: _mobileSize);

      await tester.tap(_requestsStat);
      await tester.pumpAndSettle();

      expect(find.byType(RequestsView), findsOneWidget);
      expect(sheetTop(tester), closeTo(_shortTop, 1));

      await flingSheet(tester, -120);
      await tester.pumpAndSettle();

      expect(sheetTop(tester), closeTo(_tallTop, 1));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets('flinging the sheet down stops at the short detent, then '
      'closes it', (tester) async {
    seedRequests(40);
    await pumpCard(tester, size: _mobileSize);

    await tester.tap(_requestsStat);
    await tester.pumpAndSettle();

    await flingSheet(tester, -120);
    await tester.pumpAndSettle();

    expect(sheetTop(tester), closeTo(_tallTop, 1));

    await flingSheet(tester, 200);
    await tester.pumpAndSettle();

    expect(sheetTop(tester), closeTo(_shortTop, 1));

    await flingSheet(tester, 200);
    await tester.pumpAndSettle();

    expect(find.byType(RequestsView), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a short drag below the short detent follows the finger and '
      'springs back', (tester) async {
    seedRequests(40);
    await pumpCard(tester, size: _mobileSize);

    await tester.tap(_requestsStat);
    await tester.pumpAndSettle();

    final floor = sheetTop(tester);
    final gesture = await tester.startGesture(
      Offset(_mobileSize.width / 2, floor + sheetAppBarHeight / 2),
    );
    await gesture.moveBy(const Offset(0, 140));
    await tester.pump();

    final pulled = sheetTop(tester);
    expect(pulled, greaterThan(floor + 100));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(sheetTop(tester), closeTo(floor, 1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the sheet closes from its header button', (tester) async {
    seedRequests(40);
    await pumpCard(tester, size: _mobileSize);

    await tester.tap(_requestsStat);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.byType(RequestsView), findsNothing);
    expect(find.text('Recent requests'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}
