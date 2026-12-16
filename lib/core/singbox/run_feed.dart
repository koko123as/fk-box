import 'dart:async';

/// [open]'s stream for each sing-box run: nothing while sing-box is stopped,
/// a fresh stream from each client [current] answers once a run attaches,
/// cancelled as the run detaches. [changes] fires on every attach and detach,
/// and [stopped], when given, is what follows each stop. A feed opened before
/// sing-box starts so follows it instead of failing.
Stream<T> followRuns<C extends Object, T>({
  required Stream<Object?> changes,
  required C? Function() current,
  required Stream<T> Function(C client) open,
  T Function()? stopped,
}) {
  late final StreamController<T> controller;
  StreamSubscription<Object?>? runs;
  StreamSubscription<T>? feed;
  C? following;

  void follow() {
    final client = current();
    if (identical(client, following) || controller.isClosed) return;
    final previous = feed;
    feed = null;
    if (previous != null) unawaited(previous.cancel());
    final wasRunning = following != null;
    following = client;
    if (client == null) {
      if (wasRunning && stopped != null) controller.add(stopped());
      return;
    }
    final next = open(client).listen(
      controller.add,
      onError: controller.addError,
    );
    if (controller.isPaused) next.pause();
    feed = next;
  }

  controller = StreamController<T>(
    onListen: () {
      runs = changes.listen((_) => follow());
      follow();
    },
    onPause: () => feed?.pause(),
    onResume: () => feed?.resume(),
    onCancel: () async {
      await runs?.cancel();
      await feed?.cancel();
      await controller.close();
    },
  );
  return controller.stream;
}
