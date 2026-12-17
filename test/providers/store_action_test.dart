import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/core.dart';
import 'package:mew_box/providers/database.dart';
import 'package:mew_box/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/database.dart';
import '../helpers/preferences.dart';

class _RecordingSystemAction extends SystemAction {
  static final exits = <bool>[];

  @override
  Future<void> handleExit([bool needSave = true]) async {
    exits.add(needSave);
  }
}

class _RecordingUsageAction extends UsageAction {
  static final events = <String>[];

  @override
  Future<void> close() {
    events.add('close');
    return super.close();
  }
}

class _TestProfiles extends Profiles {
  _TestProfiles(this._profiles);

  final List<Profile> _profiles;

  @override
  List<Profile> build() => _profiles;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory home;
  late CoreMocks mocks;

  setUpAll(() async {
    registerFallbackValue(0);
    home = Directory.systemTemp.createTempSync('mewbox-store-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  setUp(() async {
    await mockPreferences();
    await preferences.setVersion(7);
    mocks = coreMocks();
    when(() => mocks.api.clearEffect(any())).thenAnswer((_) async {});
    useTestDatabase();
    _RecordingSystemAction.exits.clear();
    _RecordingUsageAction.events.clear();
    debouncer.cancel(FunctionTag.savePreferences);

    final profilesDir = Directory(await appPath.profilesPath);
    if (profilesDir.existsSync()) profilesDir.deleteSync(recursive: true);
  });

  ProviderContainer buildContainer({List<Profile> profiles = const []}) {
    final container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(mocks.controller),
        systemActionProvider.overrideWith(_RecordingSystemAction.new),
        usageActionProvider.overrideWith(_RecordingUsageAction.new),
        profilesProvider.overrideWith(() => _TestProfiles(profiles)),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    return container;
  }

  Profile profile(int id) =>
      Profile(id: id, label: 'p$id', autoUpdateDuration: Duration.zero);

  group('StoreAction.handleClear', () {
    test('clears the core effect of every profile still in state', () async {
      final container = buildContainer(profiles: [profile(1), profile(2)]);

      await container.read(storeActionProvider.notifier).handleClear();

      final cleared = verify(
        () => mocks.api.clearEffect(captureAny()),
      ).captured;
      expect(cleared.toSet(), {1, 2});
    });

    test('empties the preferences it was asked to clear', () async {
      final container = buildContainer();
      expect(await preferences.getVersion(), 7);

      await container.read(storeActionProvider.notifier).handleClear();

      expect(await preferences.getVersion(), 0);
    });

    test('stops the traffic statistics collection before clearing', () async {
      final container = buildContainer();

      await container.read(storeActionProvider.notifier).handleClear();

      expect(_RecordingUsageAction.events, ['close']);
    });

    test('removes the profiles directory', () async {
      Directory(await appPath.profilesPath).createSync(recursive: true);
      final profilesDir = Directory(await appPath.profilesPath);
      expect(profilesDir.existsSync(), isTrue);
      final container = buildContainer();

      await container.read(storeActionProvider.notifier).handleClear();

      expect(profilesDir.existsSync(), isFalse);
    });

    test('exits without asking for a save', () async {
      final container = buildContainer();

      await container.read(storeActionProvider.notifier).handleClear();

      expect(
        _RecordingSystemAction.exits,
        [false],
        reason:
            'saving on the way out would write the config back over the '
            'preferences that were just cleared.',
      );
    });

    test('a pending preference save never lands after the clear', () async {
      final container = buildContainer();
      final action = container.read(storeActionProvider.notifier);

      action.savePreferencesDebounce();
      await action.handleClear();
      await Future<void>.delayed(const Duration(milliseconds: 700));

      expect(
        await preferences.getConfigMap(),
        isNull,
        reason:
            'handleClear cancels the debounced save first; without that the '
            'timer fires afterwards and writes the config straight back into '
            'the preferences that were just cleared.',
      );
    });
  });
}
