import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mew_box/core/singbox/platform.dart';
import 'package:mew_box/enum/enum.dart';

import 'app.dart';
import 'config.dart';

/// The `clash_mode` values the applied sing-box profile's rules match.
final clashModesProvider = Provider<List<String>>((ref) {
  final backend = singBoxBackend;
  final changes = backend.clashModesChanged.listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
  return backend.clashModes;
});

/// The modes among [Mode.values] that one of [clashModes] names, in any
/// case, since sing-box matches `clash_mode` ignoring it.
List<Mode> outboundModesOf(List<String> clashModes) => [
  for (final mode in Mode.values)
    if (clashModes.any((name) => name.toLowerCase() == mode.name)) mode,
];

/// The modes the mode switch offers; none hides it, as does a single one.
final outboundModesProvider = Provider<List<Mode>>((ref) {
  final modes = outboundModesOf(ref.watch(clashModesProvider));
  return modes.length > 1 ? modes : const [];
});

/// Whether the core is stopped: the pages that show what it runs are then
/// idle rather than empty.
final coreIdleProvider = Provider<bool>(
  (ref) => ref.watch(runTimeProvider.select((time) => time == null)),
);

/// The running profile's own mixed port, which the app then injects none for.
final profileMixedPortProvider = NotifierProvider<ProfileMixedPort, int?>(
  ProfileMixedPort.new,
);

class ProfileMixedPort extends Notifier<int?> {
  @override
  int? build() {
    ref.listen(runTimeProvider.select((time) => time == null), (_, stopped) {
      if (stopped) state = null;
    });
    return null;
  }

  set value(int? port) => state = port;
}

final mixedPortProvider = Provider<int>(
  (ref) =>
      ref.watch(profileMixedPortProvider) ??
      ref.watch(patchClashConfigProvider.select((state) => state.mixedPort)),
);
