import 'dart:math';

enum CoreLifecycleOutcome { applied, coalesced, superseded }

final class CoreLifecycleResult {
  final int revision;
  final CoreLifecycleOutcome outcome;

  const CoreLifecycleResult({required this.revision, required this.outcome});
}

String createCoreSessionId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
