part of '../action.dart';

typedef BuiltProfile = ({
  String? via,
  String yaml,
  String md5,
  ConfigCounts counts,
  SetupBase? base,
  int ignoredInbounds,
});

/// sing-box runs the profile's own JSON with its override merged on.
class _SetupProfileBuilder {
  const _SetupProfileBuilder();

  Future<BuiltProfile> build({required SetupState setupState}) async {
    final profileId = setupState.profileId;
    if (profileId == null) {
      return (
        yaml: '',
        via: null,
        md5: ''.toMd5(),
        counts: (groups: 0, proxies: 0, rules: 0),
        base: null,
        ignoredInbounds: 0,
      );
    }
    final profile = File(await appPath.getProfilePath('$profileId'));
    final override = File(await appPath.getSingBoxOverridePath(profileId));
    final merged = mergeSingBoxProfile(
      profile: await profile.readAsString(),
      override: await override.exists() ? await override.readAsString() : null,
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
}
