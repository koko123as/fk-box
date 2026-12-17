import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/core.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/core_mocks.dart';
import '../helpers/database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUpAll(() => loadAppLocalizations(const Locale('en')));

  setUp(() {
    useTestDatabase();
    container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(coreMocks().controller),
      ],
    );
    addTearDown(container.dispose);
  });

  test('an update all with no remote resource fails nothing', () async {
    final action = container.read(resourcesActionProvider.notifier);

    final failures = await Future.wait([
      action.updateAll(),
      action.updateAll(),
    ]);

    expect(failures.expand((items) => items), isEmpty);
  });
}
