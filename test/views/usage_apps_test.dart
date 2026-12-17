import 'package:drift/native.dart';
import 'package:mew_box/database/usage.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:mew_box/views/dashboard/style.dart';
import 'package:mew_box/views/usage/usage_apps.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/glyph_finders.dart';
import '../helpers/test_app.dart';

DateTime _noon(int daysAgo) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - daysAgo, 12);
}

UsageSample _sample(String app, int daysAgo, int up) => UsageSample(
  slot: _noon(daysAgo).toUtc(),
  app: app,
  domain: '$app.example',
  host: '',
  node: 'HK',
  direct: false,
  up: up,
  down: 1024,
);

// Drift answers on real async time while the view advances on the test
// clock, so each turn yields to both.
Future<void> _until(WidgetTester tester, bool Function() holds) async {
  for (var turn = 0; !holds(); turn++) {
    if (turn == 100) {
      fail('the expected state never came');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _pump(WidgetTester tester) async {
  await tester.runAsync(
    () => usageDatabase.ingest(1, [
      _sample('alpha', 0, 1024),
      _sample('alpha', 3, 2048),
      _sample('alpha', 20, 10240),
      _sample('alpha', 40, 102400),
      _sample('beta', 0, 4096),
    ]),
  );
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    TestApp(
      overrides: [packageIconSourceProvider.overrideWithValue(null)],
      child: const UsageAppsView(),
    ),
  );
  await _until(tester, () => _shows(find.text('alpha')));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.runAsync(usageDatabase.close);
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _askToClear(WidgetTester tester) async {
  await tester.tap(find.byGlyph(AppGlyphs.delete));
  await _until(tester, () => _shows(find.byType(AlertDialog)));
  await tester.pump(const Duration(seconds: 1));
}

Finder _action(String label) => find.descendant(
  of: find.byType(TextButton),
  matching: find.text(label),
);

void main() {
  setUp(() {
    usageDatabase = UsageDatabase(NativeDatabase.memory());
  });

  testWidgets('each app shows its day, week and month, the largest month '
      'first', (tester) async {
    await _pump(tester);

    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('Kept for $usageKeepDays days'), findsOneWidget);
    expect(find.text(dashboardTraffic(16384)), findsOneWidget);
    expect(
      find.text(
        'Today ${dashboardTraffic(2048)} · '
        'Last 7 days ${dashboardTraffic(5120)}',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Today ${dashboardTraffic(5120)} · '
        'Last 7 days ${dashboardTraffic(5120)}',
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text('alpha')).dy,
      lessThan(tester.getTopLeft(find.text('beta')).dy),
    );

    await _close(tester);
  });

  testWidgets('a cancelled clear keeps the statistics', (tester) async {
    await _pump(tester);

    await _askToClear(tester);
    await tester.tap(_action('Cancel'));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('beta'), findsOneWidget);

    await _close(tester);
  });

  testWidgets('a confirmed clear deletes every recorded day', (tester) async {
    await _pump(tester);

    await _askToClear(tester);
    expect(
      find.text(
        "Deletes all traffic statistics recorded on this device. This can't "
        'be undone.',
      ),
      findsOneWidget,
    );
    await tester.tap(_action('Clear statistics'));
    await _until(tester, () => _shows(find.text('No data')));

    expect(find.text('alpha'), findsNothing);
    final left = await tester.runAsync(
      () => usageDatabase.ranking(UsageDimension.app, 0, 99999999),
    );
    expect(left, isEmpty);

    await _close(tester);
  });
}
