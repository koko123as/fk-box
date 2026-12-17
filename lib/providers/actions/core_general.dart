part of '../action.dart';

/// Takes the general settings the Core reports into the saved ones.
@Riverpod(keepAlive: true)
class CoreGeneralAction extends _$CoreGeneralAction {
  @override
  void build() {}

  void adopt(GeneralSettings general) {
    final setup = ref.read(setupActionProvider.notifier);
    if (Mode.values.asNameMap()[general.mode] case final mode?) {
      setup.modeHeld(mode);
      if (mode != ref.read(patchClashConfigProvider).mode) {
        setup.changeMode(mode);
      }
    }
    final mixedPort = general.mixedPort;
    final refusedPort = !isUsableMixedPort(mixedPort);
    final keptPort = ref.read(patchClashConfigProvider).mixedPort;
    if (!refusedPort && mixedPort != keptPort) {
      commonPrint.log('mixed-port $keptPort -> $mixedPort from the Core');
    }
    ref
        .read(patchClashConfigProvider.notifier)
        .update(
          (state) => state.copyWith(
            logLevel:
                LogLevel.values.asNameMap()[general.logLevel] ?? state.logLevel,
            mixedPort: refusedPort ? state.mixedPort : mixedPort,
          ),
        );
    if (refusedPort) {
      dialogs.showMixedPortReset(mixedPort, keptPort);
      setup.updateConfigDebounce();
    }
  }
}
