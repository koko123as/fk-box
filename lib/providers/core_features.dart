import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mew_box/core/singbox/platform.dart';
import 'package:mew_box/core/singbox/selection.dart';
import 'package:mew_box/enum/enum.dart';

import 'app.dart';

/// What the app offers on top of the core it runs. sing-box runs its own
/// JSON as written, so what only edits a Clash config, or only Concord
/// does, has no place to show.
final class CoreFeatures {
  /// Clash YAML, share links, age-encrypted configs and profiles the app
  /// builds from its own database.
  final bool clashProfiles;

  /// The editors that rewrite a Clash config: added rules, scripts, DNS and
  /// rule providers.
  final bool clashEditors;

  /// MITM and the HTTP capture it feeds.
  final bool mitm;

  /// Unified delay, TCP concurrency and the find-process mode.
  final bool concordTuning;

  /// The mode switch offers only the modes the profile's `clash_mode` rules
  /// match, rather than all three.
  final bool modesFromProfile;

  const CoreFeatures._({
    required this.clashProfiles,
    required this.clashEditors,
    required this.mitm,
    required this.concordTuning,
    required this.modesFromProfile,
  });

  static const concord = CoreFeatures._(
    clashProfiles: true,
    clashEditors: true,
    mitm: true,
    concordTuning: true,
    modesFromProfile: false,
  );

  static const singBox = CoreFeatures._(
    clashProfiles: false,
    clashEditors: false,
    mitm: false,
    concordTuning: false,
    modesFromProfile: true,
  );

  static CoreFeatures of(ProxyCoreKind core) => switch (core) {
    ProxyCoreKind.concord => concord,
    ProxyCoreKind.singBox => singBox,
  };
}

final coreFeaturesProvider = Provider<CoreFeatures>(
  (ref) => CoreFeatures.of(selectedProxyCore),
);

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

/// The modes the mode switch offers; none hides it.
final outboundModesProvider = Provider<List<Mode>>((ref) {
  if (!ref.watch(coreFeaturesProvider).modesFromProfile) return Mode.values;
  return outboundModesOf(ref.watch(clashModesProvider));
});

/// Whether the core is stopped: the pages that show what it runs are then
/// idle rather than empty.
final coreIdleProvider = Provider<bool>(
  (ref) => ref.watch(runTimeProvider.select((time) => time == null)),
);
