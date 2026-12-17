import 'dart:async';

import '../plugins/service.dart';
import 'api/core_api.dart';
import 'desktop/model.dart';

abstract class CoreBackend {
  CoreApi get api;

  Stream<String> get crashes => const Stream.empty();

  /// The newest lifecycle revision issued so far.
  int get lifecycleRevision;

  /// The desktop session the Core runs in, null on Android or while none runs.
  DesktopCoreSession? get session => null;

  /// Whether config writes are bound to [session]: with none, there is no
  /// Core to write to.
  bool get bindsSessions => false;

  /// Whether a TUN grant is taken with the next config the Core builds, so a
  /// Core with no [session] needs no restart for it.
  bool get takesTunWithConfig => false;

  /// The service plugin that runs the VPN service on Android, null on desktop.
  Service? get androidService => null;

  /// Asked at each desktop launch: what, if anything, it needs the Helper for.
  Object? Function() helperDemand = _none;

  static Object? _none() => null;

  Future<CoreLifecycleResult> start();

  Future<CoreLifecycleResult> restart();

  Future<CoreLifecycleResult> close();
}
