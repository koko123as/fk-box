import 'dart:async';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/l10n/l10n.dart';

import 'api/errors.dart';
import 'desktop/launch_policy.dart';
import 'desktop/model.dart';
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
        CoreMethodException(isCoreUnavailable: true) =>
          appLocalizations.coreUnavailableTip,
        CoreMethodException(code: 'unsupported') =>
          appLocalizations.coreUnsupportedTip,
        CoreMethodException(details: {'clashMode': String()}) =>
          appLocalizations.modeUnavailableTip,
        CoreMethodException(:final message) => message,
        DesktopCoreFailure(
          cause: final cause? && (CoreMethodException() || TimeoutException()),
        ) =>
          userFacingErrorMessage(cause, appLocalizations),
        TimeoutException() => appLocalizations.coreUnavailableTip,
        _ => error.toString(),
      };
}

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
