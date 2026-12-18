part of '../action.dart';

typedef BuiltProfile = ({
  String json,
  String md5,
  ConfigCounts counts,
  ProfileSources sources,
});

const ProfileSources _noProfileSources = (
  override: null,
  extend: null,
  advanced: null,
  script: null,
);

/// sing-box runs the profile's own JSON with its override merged on and its
/// script, when it has one, run over that, then the global advanced pages'
/// additions, the profile's extension and the app's Tailscale node added.
class _SetupProfileBuilder {
  const _SetupProfileBuilder();

  /// [sources] stand in for what [setupState]'s files hold.
  Future<BuiltProfile> build({
    required SetupState setupState,
    TailscaleSettings? tailscale,
    ProfileSources? sources,
  }) async {
    final profileId = setupState.profileId;
    if (profileId == null) {
      return (
        json: '',
        md5: ''.toMd5(),
        counts: configCountsOf(const {}),
        sources: _noProfileSources,
      );
    }
    final read = sources ?? await this.sources(setupState);
    // '' is a file that is absent, which merge would otherwise read again.
    final merged = await merge(
      profileId,
      scriptId: setupState.scriptId,
      override: read.override ?? '',
      advanced: read.advanced ?? '',
      extend: read.extend ?? '',
      tailscale: tailscale,
      script: read.script,
    );
    return (
      json: merged.json,
      md5: merged.json.toMd5(),
      counts: merged.counts,
      sources: read,
    );
  }

  Future<ProfileSources> sources(SetupState setupState) async {
    final profileId = setupState.profileId;
    if (profileId == null) return _noProfileSources;
    final scriptId = setupState.scriptId;
    return (
      override: await _readIfExists(appPath.getSingBoxOverridePath(profileId)),
      extend: await _readIfExists(appPath.getSingBoxExtendPath(profileId)),
      advanced: await _readIfExists(appPath.singBoxAdvancedPath),
      script: scriptId == null
          ? null
          : await _readIfExists(appPath.getScriptPath('$scriptId')),
    );
  }

  Future<SingBoxProfile> merge(
    int profileId, {
    int? scriptId,
    String? override,
    String? advanced,
    String? extend,
    TailscaleSettings? tailscale,
    String? script,
  }) async {
    final profile = File(await appPath.getProfilePath('$profileId'));
    return scriptSingBoxProfile(
      profile: await profile.readAsString(),
      override:
          override ??
          await _readIfExists(appPath.getSingBoxOverridePath(profileId)),
      script: script ?? await _readScript(scriptId),
      advanced: advanced ?? await _readIfExists(appPath.singBoxAdvancedPath),
      extend:
          extend ??
          await _readIfExists(appPath.getSingBoxExtendPath(profileId)),
      tailnet: tailscale == null
          ? null
          : (settings: tailscale, detour: tailscale.detourOf(profileId)),
      runScript: handleEvaluate,
    );
  }

  Future<String?> _readIfExists(Future<String> path) async {
    final file = File(await path);
    return await file.exists() ? await file.readAsString() : null;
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
