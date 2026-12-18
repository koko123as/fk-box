part of '../action.dart';

sealed class SetupResult {
  const SetupResult();

  static const applied = _Applied();
  static const failed = _Failed();
}

final class _Applied extends SetupResult {
  const _Applied();
}

final class _Failed extends SetupResult {
  const _Failed();
}

typedef _BuildProfileFn =
    Future<BuiltProfile> Function({
      required SetupState setupState,
      TailscaleSettings? tailscale,
    });

class _SetupConfigApplier {
  _SetupConfigApplier({
    required Ref Function() ref,
    required CoreController Function() core,
    required Future<void> Function(CoreRestart? restart) admit,
    required bool Function() admitsTun,
    required _BuildProfileFn buildProfile,
    required Future<ProfileSources> Function(SetupState setupState) readSources,
    required Profile? Function() recoverMissing,
  }) : _readRef = ref,
       _core = core,
       _admit = admit,
       _admitsTun = admitsTun,
       _buildProfile = buildProfile,
       _readSources = readSources,
       _recoverMissing = recoverMissing;

  final Ref Function() _readRef;
  final CoreController Function() _core;
  final Future<void> Function(CoreRestart? restart) _admit;
  final bool Function() _admitsTun;
  final _BuildProfileFn _buildProfile;
  final Future<ProfileSources> Function(SetupState setupState) _readSources;
  final Profile? Function() _recoverMissing;

  var lastPushDuration = Duration.zero;

  Ref get _ref => _readRef();

  // The selection reaches the Core through changeProxy and the host settings
  // through a patch, not through an apply.
  SetupParams get _appliedParams => _ref
      .read(setupParamsProvider)
      .copyWith(selectedMap: const {}, host: null);

  /// What the Core is to run.
  PatchClashConfig effectivePatchConfig(PatchClashConfig config) =>
      effectiveConfigOf(
        config,
        tunAllowed: _admitsTun(),
        safeMode: _ref.read(safeModeProvider),
      );

  ConfigInputs _effectiveInputs() {
    final inputs = _ref.read(configInputsProvider);
    return inputs.copyWith(
      patchConfig: effectivePatchConfig(inputs.patchConfig),
    );
  }

  Future<bool> inputsApplied() async {
    final applied = switch (globalState.appliedConfig) {
      AppliedRunning(:final built?) => built.inputs,
      _ => null,
    };
    if (applied == null) {
      return false;
    }
    final profileId = _ref.read(currentProfileIdProvider);
    final SetupState setupState;
    final ProfileSources sources;
    try {
      setupState = await _ref.read(setupStateProvider(profileId).future);
      sources = await _readSources(setupState);
    } catch (_) {
      return false;
    }
    return applied == (setupState, _effectiveInputs(), _appliedParams, sources);
  }

  Future<void> loadConfigWarnings() async {
    try {
      final warnings = await _core().getConfigWarnings();
      _ref.read(configWarningsStateProvider.notifier).report(warnings);
    } catch (error) {
      commonPrint.log(
        'config warnings unavailable: ${compactError(error)}',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }

  /// An apply carries the host settings; a resume that applies nothing sends
  /// them too, for a Core that started from params saved before they did, and
  /// the options, which hand the CA trust a native start checked back to the
  /// app's own check.
  Future<void> _patchHostSettings() async {
    try {
      await _core().updateConfig(
        ConfigPatch(
          host: HostSettings(hostCredential: _ref.read(hostCredentialProvider)),
          options: coreOptionsArgOf(_ref.read(coreOptionsProvider)),
        ),
      );
    } catch (error) {
      commonPrint.log(
        'host settings: ${compactError(error)}',
        logLevel: coreFailureLogLevel(error),
      );
    }
  }

  Future<Profile?> _refreshCurrentProfile() async {
    Profile? current() =>
        _ref.read(currentProfileProvider) ?? _recoverMissing();
    final profile = current();
    if (profile == null) return null;
    // A refresh failure is surfaced by safeRun; setup keeps the old profile.
    await globalState.safeRun(
      () => _ref.read(profilesActionProvider.notifier).restoreFile(profile),
    );
    // The profile may have been deleted or edited while its file downloaded.
    return current();
  }

  Future<void> _pushToCore({
    required Profile? profile,
    required BuiltProfile? realProfile,
    required SetupParams setupParams,
    required Future<void> Function()? preloadInvoke,
    required FutureOr Function()? onUpdated,
  }) async {
    final configFilePath = await appPath.configFilePath;
    await File(configFilePath).writeAsStringAtomically(realProfile?.json ?? '');
    final profileId = profile?.id;
    final sync = _ref.read(coreStateSyncProvider);
    var outcome = ApplyOutcome.failed;
    sync.applyStarted();
    try {
      await _core().setupConfig(
        params: setupParams,
        preloadInvoke: preloadInvoke,
        onApplied: () {
          outcome = realProfile == null
              ? ApplyOutcome.rejected
              : ApplyOutcome.applied;
        },
      );
    } on CoreMethodException catch (error) {
      if (error.kind != 'rejected') {
        rethrow;
      }
      outcome = ApplyOutcome.rejected;
      await loadConfigWarnings();
      recordConfig(const AppliedFallback());
      await globalState.safeRun(() => onUpdated?.call());
      throw MessageException(error.message);
    } finally {
      sync.applyEnded(profileId, outcome: outcome);
      if (realProfile == null && outcome == ApplyOutcome.rejected) {
        try {
          await preferences.saveAppliedConfigMark(
            const AppliedConfigMark.emptyFallback(),
          );
        } catch (error) {
          commonPrint.log(
            'save applied config mark: ${compactError(error)}',
            logLevel: LogLevel.warning,
          );
        }
      }
    }
  }

  void recordConfig(AppliedConfig value) {
    globalState.appliedConfig = value;
  }

  Future<void> _markUnknown() async {
    // Go runs its proxyless default for a rejected config: nothing is known until the push succeeds.
    recordConfig(const AppliedUnknown());
    await preferences.saveAppliedConfigMark(const AppliedConfigMark.none());
    if (system.isAndroid) {
      await _ref.read(vpnOptionsProvider.future);
      await preferences.saveShareState(_ref.read(sharedStateProvider));
    }
  }

  Future<void> _recordApplied(
    AppliedConfig applied, {
    required FutureOr Function()? onUpdated,
  }) async {
    await loadConfigWarnings();
    recordConfig(applied);
    if (applied case AppliedRunning(:final md5)) {
      await preferences.saveAppliedConfigMark(AppliedConfigMark.valid(md5));
    }
    await onUpdated?.call();
  }

  Future<SetupResult> apply({
    bool force = false,
    bool silence = false,
    Future<void> Function()? preloadInvoke,
    FutureOr Function()? onUpdated,
    FutureOr Function()? onUnchanged,
    CoreRestart? restart,
  }) async {
    final profile = await _refreshCurrentProfile();
    commonPrint.log('setup ===> ${profile?.realLabel}');
    await _admit(restart);
    final pushWatch = Stopwatch()..start();
    final inputs = _effectiveInputs();
    // Recaptured so _start's catch can roll back after safeRun swallows it.
    (Object, StackTrace)? handoffFailure;
    // Rethrown once the progress ends, so it reaches the caller and not safeRun's banner.
    (Object, StackTrace)? prepareFailure;
    var setupFailed = false;
    var profileFailed = false;
    AppliedConfig? unchanged;
    await globalState.loadingRun(
      () async {
        SetupState? setupState;
        final realProfile = await globalState.safeRun(() async {
          final state = await _ref.read(setupStateProvider(profile?.id).future);
          setupState = state;
          return _buildProfile(setupState: state, tailscale: inputs.tailscale);
        }, title: 'build profile');
        profileFailed = realProfile == null;
        final SetupParams setupParams;
        final AppliedConfig onceApplied;
        try {
          setupParams = _ref.read(setupParamsProvider);
          onceApplied = switch ((setupState, realProfile)) {
            (final state?, final built?) => AppliedRunning(built.md5, (
              counts: built.counts,
              inputs: (state, inputs, _appliedParams, built.sources),
            )),
            _ => const AppliedFallback(),
          };
          if (onceApplied case AppliedRunning(
            :final md5,
          ) when md5 == globalState.lastConfigMd5 && !force) {
            unchanged = onceApplied;
            return;
          }
          await _markUnknown();
        } catch (e, s) {
          prepareFailure = (e, s);
          return;
        }
        try {
          await _pushToCore(
            profile: profile,
            realProfile: realProfile,
            setupParams: setupParams,
            preloadInvoke: preloadInvoke,
            onUpdated: onUpdated,
          );
        } catch (e, s) {
          setupFailed = true;
          if (preloadInvoke != null) {
            handoffFailure = (e, s);
          }
          rethrow;
        }
        await _recordApplied(onceApplied, onUpdated: onUpdated);
      },
      silence: true,
      tag: !silence ? LoadingTag.proxies : null,
    );
    if (prepareFailure != null) {
      Error.throwWithStackTrace(prepareFailure!.$1, prepareFailure!.$2);
    }
    if (unchanged != null) {
      recordConfig(unchanged!);
      await preloadInvoke?.call();
      await loadConfigWarnings();
      await _patchHostSettings();
      await onUnchanged?.call();
      return SetupResult.applied;
    }
    lastPushDuration = pushWatch.elapsed;
    if (handoffFailure != null) {
      Error.throwWithStackTrace(handoffFailure!.$1, handoffFailure!.$2);
    }
    if (setupFailed || profileFailed) {
      return SetupResult.failed;
    }
    return SetupResult.applied;
  }
}
