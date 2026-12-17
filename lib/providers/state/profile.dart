part of '../state.dart';

@riverpod
ProfilesState profilesState(Ref ref) {
  final currentProfileId = ref.watch(currentProfileIdProvider);
  final profiles = ref.watch(profilesProvider);
  return ProfilesState(profiles: profiles, currentProfileId: currentProfileId);
}

@riverpod
Profile? currentProfile(Ref ref) {
  final profileId = ref.watch(currentProfileIdProvider);
  return ref.watch(
    profilesProvider.select((state) => state.getProfile(profileId)),
  );
}

@riverpod
Profile? profile(Ref ref, int? profileId) {
  return ref.watch(
    profilesProvider.select((state) => state.getProfile(profileId)),
  );
}

Duration? _noRetry(int retryCount, Object error) => null;

@Riverpod(retry: _noRetry)
Future<TailnetProxies> tailnetTargets(Ref ref, int id) async {
  ref.watch(profileProvider(id).select((p) => p?.lastUpdateDate));
  final core = ref.read(coreHandlerProvider);
  return tailnetProxiesOf(await core.getProfileOutbounds(id));
}

/// What the user set over the profile: the app's overrides.
@riverpod
ProfileOverrides profileOverrides(Ref ref, int? profileId) {
  final profile = ref.watch(profileProvider(profileId));
  return ref.watch(
    patchClashConfigProvider.select(
      (state) => ProfileOverrides(
        tailscaleDialerProxy: profile?.overrides.tailscaleDialerProxy,
        dns: state.dns,
        dnsOverrideKeys: state.dnsOverrideKeys.intersection(
          DnsOverrideKey.normalProfileKeys,
        ),
        tun: state.tunOverride,
        tunOverrideKeys: state.tunOverrideKeys,
      ),
    ),
  );
}

@riverpod
Future<SetupState> setupState(Ref ref, int? profileId) async {
  final profile = ref.watch(profileProvider(profileId));
  return SetupState(
    profileId: profileId,
    profileLastUpdateDate: profile?.lastUpdateDate?.millisecondsSinceEpoch,
    profileType: profile?.type ?? ProfileType.file,
    overrides: ref.watch(profileOverridesProvider(profileId)),
  );
}
