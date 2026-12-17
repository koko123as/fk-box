part of '../action.dart';

typedef BuiltProfile = ({
  String? via,
  String yaml,
  String md5,
  ConfigCounts counts,
  SetupBase? base,
  int ignoredInbounds,
});

/// sing-box runs the profile's own JSON with its override merged on and its
/// script, when it has one, run over that.
class _SetupProfileBuilder {
  const _SetupProfileBuilder();

  Future<BuiltProfile> build({required SetupState setupState}) async {
    final profileId = setupState.profileId;
    if (profileId == null) {
      return (
        yaml: '',
        via: null,
        md5: ''.toMd5(),
        counts: configCountsOf(const {}),
        base: null,
        ignoredInbounds: 0,
      );
    }
    final profile = File(await appPath.getProfilePath('$profileId'));
    final override = File(await appPath.getSingBoxOverridePath(profileId));
    final merged = await scriptSingBoxProfile(
      profile: await profile.readAsString(),
      override: await override.exists() ? await override.readAsString() : null,
      script: await _readScript(setupState.scriptId),
      runScript: handleEvaluate,
    );
    return (
      yaml: merged.json,
      via: null,
      md5: merged.json.toMd5(),
      counts: merged.counts,
      base: null,
      ignoredInbounds: 0,
    );
  }

  Future<String?> _readScript(int? scriptId) async {
    if (scriptId == null) return null;
    final file = File(await appPath.getScriptPath('$scriptId'));
    if (!await file.exists()) {
      throw const ProfileConfigException(ProfileConfigError.scriptMissing);
    }
    return file.readAsString();
  }
}
