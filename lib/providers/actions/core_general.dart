part of '../action.dart';

/// Takes the general settings the Core reports into the saved ones; a
/// profile's own mixed port serves the run and leaves the saved port alone.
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
    ref.read(profileMixedPortProvider.notifier).value =
        switch (general.mixedPort) {
          final port? when isUsableMixedPort(port) => port,
          _ => null,
        };
    ref
        .read(patchClashConfigProvider.notifier)
        .update(
          (state) => state.copyWith(
            logLevel:
                LogLevel.values.asNameMap()[general.logLevel] ?? state.logLevel,
          ),
        );
  }
}
