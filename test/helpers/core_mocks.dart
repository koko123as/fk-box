import 'dart:async';

import 'package:mew_box/core/core.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mocktail/mocktail.dart';

final class DecodedProxiesReset extends ProxiesReset {
  @override
  final ProxyGroupsDto groups;

  const DecodedProxiesReset(this.groups);
}

/// The Core's general settings; the defaults are a new install's.
GeneralSettings generalSettings({
  String mode = 'rule',
  String logLevel = 'error',
  int mixedPort = 7890,
}) => GeneralSettings(mode: mode, logLevel: logLevel, mixedPort: mixedPort);

GeneralStateDto generalState(
  int seq, {
  GeneralSettings? general,
  Map<String, String> selections = const {},
  bool fellBack = false,
}) => GeneralStateDto(
  seq: seq,
  general: general ?? generalSettings(),
  selections: selections,
  fellBack: fellBack,
);

class MockCoreApi extends Mock implements CoreApi {}

class MockCoreBackend extends Mock implements CoreBackend {}

typedef CoreMocks = ({
  MockCoreBackend backend,
  MockCoreApi api,
  CoreController controller,
});

/// The model-level helpers of [ModelApi] call [MockCoreApi], so stub the
/// underlying call.
CoreMocks coreMocks() {
  final backend = MockCoreBackend();
  final api = MockCoreApi();
  when(() => backend.api).thenReturn(api);
  when(() => backend.lifecycleRevision).thenReturn(0);
  when(() => backend.bindsSessions).thenReturn(false);
  when(() => backend.takesTunWithConfig).thenReturn(false);
  when(() => backend.crashes).thenAnswer((_) => const Stream<String>.empty());
  return (
    backend: backend,
    api: api,
    controller: CoreController.scoped(backend),
  );
}

void stubSilentFeeds(MockCoreApi api) {
  registerFallbackValue(LogLevel.info);
  when(
    () => api.watchEvents(
      delays: any(named: 'delays'),
      state: any(named: 'state'),
    ),
  ).thenAnswer((_) => const Stream.empty());
  when(() => api.general()).thenAnswer(
    (_) async => GeneralStateDto(
      seq: 0,
      general: generalSettings(),
      selections: const {},
    ),
  );
  when(() => api.watchConnections()).thenAnswer((_) => const Stream.empty());
  when(() => api.reinject()).thenAnswer((_) async {});
  when(() => api.watchProxies()).thenAnswer((_) => const Stream.empty());
  when(() => api.watchRoute()).thenAnswer((_) => const Stream.empty());
  when(() => api.watchEngineStatus()).thenAnswer((_) => const Stream.empty());
  when(
    () => api.watchLogs(level: any(named: 'level')),
  ).thenAnswer((_) => const Stream.empty());
  when(
    () => api.watchTraffic(
      intervalMs: any(named: 'intervalMs'),
      onlyProxy: any(named: 'onlyProxy'),
      changesOnly: any(named: 'changesOnly'),
    ),
  ).thenAnswer((_) => const Stream.empty());
}
