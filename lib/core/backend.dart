import 'dart:async';

import '../plugins/service.dart';
import 'api/core_api.dart';
import 'desktop/model.dart';

abstract class CoreBackend {
  CoreApi get api;

  Stream<String> get crashes => const Stream.empty();

  /// The newest lifecycle revision issued so far.
  int get lifecycleRevision;

  /// The service plugin that runs the VPN service on Android, null on desktop.
  Service? get androidService => null;

  Future<CoreLifecycleResult> start();

  Future<CoreLifecycleResult> restart();

  Future<CoreLifecycleResult> close();

  /// Tries again to reach a run the app is not attached to, as the app
  /// comes back to the foreground; nothing when there is none.
  void reattach() {}
}
