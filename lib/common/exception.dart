final class MessageException implements Exception {
  final String message;

  const MessageException(this.message);

  @override
  String toString() => message;
}

enum SingBoxError {
  notRunning,
  stopFailed,
  noRelease,
  checksumMismatch,
  wrongVersion,
  noBinary,
  downloadFailed,
  insecureFeature,
  externalPath,
}

/// A sing-box failure that `userFacingErrorMessage` words for the user.
final class SingBoxException implements Exception {
  final SingBoxError kind;
  final String? detail;
  final String? expected;

  const SingBoxException(this.kind, [this.detail, this.expected]);

  @override
  String toString() => detail == null
      ? 'SingBoxException(${kind.name})'
      : 'SingBoxException(${kind.name}): $detail';
}

enum ProfileConfigError {
  empty,
  shareLink,
  notJson,
  notObject,
  clash,
  notUtf8,
  overrideNotJson,
  overrideNotObject,
  extendNotJson,
  extendNotObject,
  extendNotList,
  inboundsNotList,
  checkFailed,
  scriptFailed,
  scriptNotObject,
  scriptNotJson,
  scriptMissing,
}

/// A profile, its override or its script that cannot run. [detail] is what
/// the parser, the script engine or sing-box said, as they said it.
final class ProfileConfigException implements Exception {
  final ProfileConfigError kind;
  final String? detail;

  const ProfileConfigException(this.kind, [this.detail]);

  @override
  String toString() => detail == null
      ? 'ProfileConfigException(${kind.name})'
      : 'ProfileConfigException(${kind.name}): $detail';
}

/// [reason] is DownloadManager's COLUMN_REASON, null without a download.
final class SystemDownloadException implements Exception {
  final int? reason;

  const SystemDownloadException(this.reason);

  @override
  String toString() => 'SystemDownloadException: $reason';
}

/// The release lacks [name], or its checksum file does not list it.
final class ReleaseFileMissingException implements Exception {
  final String name;

  const ReleaseFileMissingException(this.name);

  @override
  String toString() => 'ReleaseFileMissingException: $name';
}

final class ReleaseNotVerifiedException implements Exception {
  final String name;

  const ReleaseNotVerifiedException(this.name);

  @override
  String toString() => 'ReleaseNotVerifiedException: $name';
}
