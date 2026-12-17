import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/database.dart';
import 'package:mew_box/providers/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/database.dart';
import '../helpers/test_profiles.dart';

void main() {
  setUp(useTestDatabase);

  testWidgets('a setup reads the type and last update of its profile', (
    tester,
  ) async {
    final updated = DateTime.utc(2026, 7, 26, 10);
    final profile = Profile(
      id: 1,
      type: ProfileType.url,
      url: 'https://example.com/sub',
      lastUpdateDate: updated,
      autoUpdateDuration: Duration.zero,
    );
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(() => TestProfiles([profile])),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SizedBox.shrink(),
      ),
    );

    final state = await container.read(setupStateProvider(profile.id).future);

    expect(state.profileId, profile.id);
    expect(state.profileType, ProfileType.url);
    expect(state.profileLastUpdateDate, updated.millisecondsSinceEpoch);
  });

  testWidgets('a setup without a profile builds a file profile', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [profilesProvider.overrideWith(() => TestProfiles())],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SizedBox.shrink(),
      ),
    );

    final state = await container.read(setupStateProvider(null).future);

    expect(state.profileId, isNull);
    expect(state.profileType, ProfileType.file);
    expect(state.profileLastUpdateDate, isNull);
  });
}
