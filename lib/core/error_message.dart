import 'dart:async';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/l10n/l10n.dart';

import 'api/errors.dart';
import 'desktop/helper_client.dart';
import 'desktop/launch_policy.dart';
import 'network_error.dart';

String? coreLaunchBlockedMessage(
  Object error,
  AppLocalizations appLocalizations,
) {
  if (!isPolicyBlockedLaunch(error)) {
    return null;
  }
  return switch (smartAppControlStateReader()) {
    SmartAppControlState.on || SmartAppControlState.evaluation =>
      appLocalizations.coreBlockedBySmartAppControlTip,
    _ => appLocalizations.coreBlockedByPolicyTip(launchOsError(error)!),
  };
}

String userFacingErrorMessage(Object error, AppLocalizations appLocalizations) {
  return networkErrorMessage(error, appLocalizations) ??
      coreLaunchBlockedMessage(error, appLocalizations) ??
      switch (error) {
        ReleaseNotVerifiedException() => appLocalizations.updateNotVerified,
        SystemDownloadException() => appLocalizations.updateDownloadFailed,
        HelperException(code: 'insecureFeature', :final message) =>
          appLocalizations.elevatedInsecureFeatureTip(message),
        HelperException(code: 'externalPath', :final message) =>
          appLocalizations.elevatedExternalPathTip(message),
        CoreMethodException(isCoreUnavailable: true) =>
          appLocalizations.coreUnavailableTip,
        CoreMethodException(code: 'unsupported') =>
          appLocalizations.coreUnsupportedTip,
        CoreMethodException(details: {'clashMode': String()}) =>
          appLocalizations.modeUnavailableTip,
        CoreMethodException(:final message) => message,
        TimeoutException() => appLocalizations.coreUnavailableTip,
        ProfileConfigException(:final kind, :final detail) =>
          _profileConfigMessage(kind, detail ?? '', appLocalizations),
        SingBoxException(:final kind, :final detail, :final expected) =>
          _singBoxMessage(kind, detail ?? '', expected ?? '', appLocalizations),
        _ => error.toString(),
      };
}

String _profileConfigMessage(
  ProfileConfigError kind,
  String detail,
  AppLocalizations appLocalizations,
) => switch (kind) {
  ProfileConfigError.empty => appLocalizations.emptyTip(
    appLocalizations.profile,
  ),
  ProfileConfigError.shareLink => appLocalizations.shareLinkUnsupportedTip,
  ProfileConfigError.notJson => appLocalizations.profileNotJsonTip(detail),
  ProfileConfigError.notObject => appLocalizations.profileNotObjectTip,
  ProfileConfigError.clash => appLocalizations.clashProfileUnsupportedTip,
  ProfileConfigError.notUtf8 => appLocalizations.profileNotUtf8Tip,
  ProfileConfigError.overrideNotJson => appLocalizations.overrideNotJsonTip(
    detail,
  ),
  ProfileConfigError.overrideNotObject => appLocalizations.overrideNotObjectTip,
  ProfileConfigError.extendNotJson => appLocalizations.extendNotJsonTip(detail),
  ProfileConfigError.extendNotObject => appLocalizations.extendNotObjectTip,
  ProfileConfigError.extendNotList => appLocalizations.extendNotListTip(detail),
  ProfileConfigError.inboundsNotList => appLocalizations.inboundsNotListTip,
  ProfileConfigError.checkFailed =>
    detail.isEmpty
        ? appLocalizations.configCheckFailed
        : appLocalizations.configCheckFailedTip(detail),
  ProfileConfigError.scriptFailed => appLocalizations.scriptFailedTip(detail),
  ProfileConfigError.scriptNotObject => appLocalizations.scriptNotObjectTip,
  ProfileConfigError.scriptNotJson => appLocalizations.scriptNotJsonTip(detail),
  ProfileConfigError.scriptMissing => appLocalizations.scriptMissingTip,
};

String _singBoxMessage(
  SingBoxError kind,
  String detail,
  String expected,
  AppLocalizations appLocalizations,
) => switch (kind) {
  SingBoxError.notRunning => appLocalizations.memoryCoreNotRunning,
  SingBoxError.stopFailed => appLocalizations.singBoxStopFailedTip,
  SingBoxError.noRelease => appLocalizations.singBoxNoReleaseTip,
  SingBoxError.checksumMismatch => appLocalizations.singBoxChecksumTip,
  SingBoxError.wrongVersion => appLocalizations.singBoxWrongVersionTip(
    detail.isEmpty ? appLocalizations.unknown : detail,
    expected,
  ),
  SingBoxError.noBinary => appLocalizations.singBoxNoBinaryTip,
  SingBoxError.downloadFailed => appLocalizations.singBoxDownloadFailedTip(
    detail,
  ),
  SingBoxError.insecureFeature => appLocalizations.elevatedInsecureFeatureTip(
    detail,
  ),
  SingBoxError.externalPath => appLocalizations.elevatedExternalPathTip(detail),
};

String coreSessionLostMessage(
  Object? cause,
  AppLocalizations appLocalizations,
) {
  final reason = cause == null
      ? ''
      : userFacingErrorMessage(cause, appLocalizations);
  return reason.isEmpty
      ? appLocalizations.coreStoppedDesc
      : appLocalizations.coreStoppedWithReason(reason);
}
