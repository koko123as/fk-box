part of '../action.dart';

mixin _SetupTunAuthorization on _$SetupAction {
  CoreController get _core;

  TunAuthorization get _tun => ref.read(tunAuthorizationStateProvider);

  set _tun(TunAuthorization next) =>
      ref.read(tunAuthorizationStateProvider.notifier).value = next;

  /// Asks for the TUN grant the config needs; [restart] claims it as it is
  /// published.
  Future<void> _admit(CoreRestart? restart) async {
    await requestAdmin(
      ref.read(patchClashConfigProvider).tun.enable,
      onGrant: restart?._hold,
    );
  }

  void _revokeTunGrant(TunGrant grant) {
    if (identical(grant, _tun)) {
      _tun = const TunUnasked();
    }
  }

  /// sing-box takes the TUN with each config it builds, and runs it elevated
  /// when the Helper is ready.
  bool _admitsTun() => _tun is TunGrant;

  void disableTunThisRun(String message) {
    if (_tun is TunDisabled) {
      return;
    }
    _tun = const TunDisabled();
    dialogs.showBanner(message, level: BannerLevel.error);
  }

  @protected
  Future<AuthorizeCode> authorizeCore() {
    return corePrivilege.authorizeCore();
  }

  /// Android's TUN comes from VpnService or the root mode, never from the
  /// app's TUN setting, which a desktop backup can still carry there.
  @protected
  bool get tunNeedsAuthorization => system.isDesktop;

  bool _tunWanted(bool enableTun) =>
      enableTun && tunNeedsAuthorization && !ref.read(safeModeProvider);

  @visibleForTesting
  Future<TunGrant?> requestAdmin(
    bool enableTun, {
    void Function(TunGrant grant)? onGrant,
  }) async {
    if (!_tunWanted(enableTun) || _tun is! TunUnasked) {
      return null;
    }
    _tun = const TunAsking();

    final AuthorizeCode code;
    try {
      code = await authorizeCore();
    } catch (_) {
      if (_tun is TunAsking) {
        _tun = const TunUnasked();
      }
      rethrow;
    }
    // A Core TUN fault may have disabled it meanwhile.
    if (_tun is! TunAsking) {
      return null;
    }

    switch (code) {
      case AuthorizeCode.success || AuthorizeCode.none:
        final grant = TunGrant();
        _tun = grant;
        onGrant?.call(grant);
        return grant;
      case AuthorizeCode.error || AuthorizeCode.insecureInstallDir:
        disableTunThisRun(
          code == AuthorizeCode.insecureInstallDir
              ? currentAppLocalizations.helperInsecureDirTip
              : currentAppLocalizations.tunAuthorizationFailed,
        );
        return null;
    }
  }
}
