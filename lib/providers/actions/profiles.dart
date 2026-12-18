part of '../action.dart';

@Riverpod(keepAlive: true)
class ProfilesAction extends _$ProfilesAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  Future<String?> _validateProfile(String path) => _core.validateConfig(path);

  @override
  void build() {}

  void updateCurrentSelectedMap(String groupName, String proxyName) {
    final currentProfile = ref.read(currentProfileProvider);
    if (currentProfile != null &&
        currentProfile.selectedMap[groupName] != proxyName) {
      final selectedMap = Map<String, String>.from(currentProfile.selectedMap)
        ..[groupName] = proxyName;
      ref
          .read(profilesProvider.notifier)
          .put(currentProfile.copyWith(selectedMap: selectedMap));
    }
  }

  /// An empty [proxyName] forgets the group's pick.
  void setSelection(int profileId, String groupName, String proxyName) {
    final profile = ref.read(profilesProvider).getProfile(profileId);
    if (profile == null ||
        (profile.selectedMap[groupName] ?? '') == proxyName) {
      return;
    }
    final selectedMap = Map<String, String>.from(profile.selectedMap);
    if (proxyName.isEmpty) {
      selectedMap.remove(groupName);
    } else {
      selectedMap[groupName] = proxyName;
    }
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(selectedMap: selectedMap));
  }

  Future<void> deleteProfile(int id) async {
    await ref.read(profilesProvider.notifier).del(id);
    await _deleteFiles(id);
    final currentProfileId = ref.read(currentProfileIdProvider);
    if (currentProfileId == id) {
      ref.read(currentProfileIdProvider.notifier).value = ref
          .read(profilesProvider)
          .firstOrNull
          ?.id;
    }
  }

  /// Keeps [source] as the JSON a sing-box profile's run merges onto it:
  /// objects merge key by key, anything else replaces, and empty removes it.
  Future<void> saveSingBoxOverride(int profileId, String source) async {
    final file = File(await appPath.getSingBoxOverridePath(profileId));
    if (source.trim().isEmpty) {
      await file.safeDelete();
    } else {
      parseSingBoxOverride(source);
      await file.parent.create(recursive: true);
      await file.writeAsStringAtomically(source);
    }
    if (profileId == ref.read(currentProfileIdProvider)) {
      ref
          .read(setupActionProvider.notifier)
          .applyProfileDebounce(silence: true);
    }
  }

  Future<void> saveSingBoxExtend(int profileId, String source) async {
    final file = File(await appPath.getSingBoxExtendPath(profileId));
    if (source.trim().isEmpty) {
      await file.safeDelete();
    } else {
      parseSingBoxExtend(source);
      await file.parent.create(recursive: true);
      await file.writeAsStringAtomically(source);
    }
    if (profileId == ref.read(currentProfileIdProvider)) {
      ref
          .read(setupActionProvider.notifier)
          .applyProfileDebounce(silence: true);
    }
  }

  /// Throws what sing-box says of the run [override] or [extend] makes.
  Future<void> checkExtension(
    int profileId, {
    String? override,
    String? extend,
  }) => _checkRun(profileId, override: override, extend: extend);

  /// sing-box checks the JSON an apply would write with these sources.
  Future<void> _checkRun(
    int profileId, {
    String? override,
    String? extend,
    String? advanced,
  }) async {
    const builder = _SetupProfileBuilder();
    final setupState = await ref.read(setupStateProvider(profileId).future);
    final read = await builder.sources(setupState);
    final built = await builder.build(
      setupState: setupState,
      sources: (
        override: override ?? read.override,
        extend: extend ?? read.extend,
        advanced: advanced ?? read.advanced,
        script: read.script,
      ),
      tailscale: ref.read(tailscaleSettingProvider),
    );
    final issue = await validateConfigWithData(utf8.encode(built.json));
    if (issue != null) throw MessageException(issue);
  }

  Future<TailnetProxies> tailnetTargets(int profileId) async {
    final profile = ref.read(profilesProvider).getProfile(profileId);
    final merged = await const _SetupProfileBuilder().merge(
      profileId,
      scriptId: profile?.scriptId,
    );
    return tailnetProxiesOf(jsonDecode(merged.json) as Map<String, Object?>);
  }

  Future<SingBoxAdvanced> loadSingBoxAdvanced() async {
    final file = File(await appPath.singBoxAdvancedPath);
    if (!await file.exists()) return const SingBoxAdvanced();
    return SingBoxAdvanced.parse(await file.readAsString());
  }

  /// Keeps [advanced] once sing-box accepts the current profile's run with it.
  Future<void> saveSingBoxAdvanced(SingBoxAdvanced advanced) async {
    final source = advanced.encode();
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId != null) await _checkRun(profileId, advanced: source);
    final file = File(await appPath.singBoxAdvancedPath);
    if (source.isEmpty) {
      await file.safeDelete();
    } else {
      await file.parent.create(recursive: true);
      await file.writeAsStringAtomically(source);
    }
    if (profileId != null) {
      ref
          .read(setupActionProvider.notifier)
          .applyProfileDebounce(silence: true);
    }
  }

  Future<SingBoxTags> currentSingBoxTags() async {
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return noSingBoxTags;
    final profile = ref.read(profilesProvider).getProfile(profileId);
    try {
      final merged = await const _SetupProfileBuilder().merge(
        profileId,
        scriptId: profile?.scriptId,
      );
      return singBoxTagsOf(jsonDecode(merged.json) as Map<String, Object?>);
    } on Exception {
      return noSingBoxTags;
    }
  }

  Future<void> addCustomProfile(String label, Uint8List content) async {
    final profile = await Profile.normal(
      label: label,
    ).saveFile(content, validate: _validateProfile);
    putProfile(profile);
  }

  Future<String?> validateConfigWithData(List<int> data) async {
    return _core.validateConfigWithData(data);
  }

  void putProfile(Profile profile) {
    ref.read(profilesProvider.notifier).put(profile);
    if (ref.read(currentProfileIdProvider) != null) return;
    ref.read(currentProfileIdProvider.notifier).value = profile.id;
  }

  bool _updatingAll = false;

  /// All start at once, so a save can end any one while the rest download.
  Future<void> updateProfiles() async {
    if (_updatingAll) return;
    _updatingAll = true;
    final failures = <UpdatingMessage>[];
    try {
      await Future.wait([
        for (final profile in ref.read(profilesProvider))
          if (profile.type == ProfileType.url)
            updateProfile(profile).catchError((Object e) {
              failures.add(
                UpdatingMessage(
                  label: profile.realLabel,
                  message: userFacingErrorMessage(e, currentAppLocalizations),
                ),
              );
            }),
      ]);
    } finally {
      _updatingAll = false;
    }
    dialogs.showFailures(failures);
  }

  Future<void> saveProfile(Profile profile) {
    ref.read(profilesProvider.notifier).put(profile);
    return updateProfile(profile);
  }

  /// A download under way for [profile] no longer lands on the saved config.
  Future<void> saveContent(Profile profile, Uint8List bytes) async {
    final keys = ref.read(updatingKeysProvider.notifier);
    final saved = await profile.saveFile(
      bytes,
      validate: _validateProfile,
      onWrite: () => keys.stopKeys([profile.updatingKey]),
    );
    putProfile(saved);
  }

  Future<void> restoreFile(Profile profile) async {
    if (profile.type == ProfileType.url) {
      await _refresh(profile, ifMissing: true);
    }
  }

  /// Null, nothing written, once [profile] is gone or reads from another URL.
  Future<Profile?> _refresh(Profile profile, {bool ifMissing = false}) async {
    final keys = ref.read(updatingKeysProvider.notifier);
    final operation = keys.start(profile.updatingKey);
    bool isCurrent() =>
        ref.read(profilesProvider).getProfile(profile.id)?.url == profile.url &&
        keys.isActive(profile.updatingKey, operation);
    try {
      if (ifMissing && await (await profile.file).exists()) return null;
      if (!isCurrent()) return null;
      final updated = await profile.refresh(
        validate: _validateProfile,
        accept: isCurrent,
      );
      final latest = ref.read(profilesProvider).getProfile(profile.id);
      if (latest == null) {
        await _deleteFiles(profile.id);
        return null;
      }
      if (updated == null) return null;
      final saved = latest.copyWith(
        label: latest.label.takeFirstValid([updated.label]),
        subscriptionInfo: updated.subscriptionInfo,
        lastUpdateDate: updated.lastUpdateDate,
      );
      ref.read(profilesProvider.notifier).put(saved);
      return saved;
    } finally {
      keys.stop(profile.updatingKey, operation);
    }
  }

  /// [ifMissing] leaves a profile alone that has its config by now.
  Future<void> updateProfile(Profile profile, {bool ifMissing = false}) async {
    final newProfile = await _refresh(profile, ifMissing: ifMissing);
    if (newProfile == null) return;
    if (profile.id == ref.read(currentProfileIdProvider)) {
      ref
          .read(setupActionProvider.notifier)
          .applyProfileDebounce(silence: true);
    }
  }

  Future<void> addProfileFormFile() async {
    final platformFile = await globalState.safeRun(picker.pickerFile);
    if (platformFile == null) return;
    final bytes = await platformFile.readBytes();
    await addProfileFromBytes(bytes, label: platformFile.name);
  }

  Future<void> addProfileFromBytes(
    Uint8List bytes, {
    required String label,
  }) async {
    globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    ref.read(currentPageLabelProvider.notifier).toProfiles();
    final profile = await globalState.loadingRun(
      tag: LoadingTag.profiles,
      () => Profile.normal(
        label: label,
      ).saveFile(bytes, validate: _validateProfile),
      title: currentAppLocalizations.addProfile,
    );
    if (profile != null) {
      putProfile(profile);
    }
  }

  void _showProfiles() {
    if (globalState.navigatorKey.currentState?.canPop() ?? false) {
      globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    ref.read(currentPageLabelProvider.notifier).value = PageLabel.profiles;
  }

  Future<void> addProfileFromLink(String link, {String? label}) async {
    _showProfiles();
    final profile = await globalState.loadingRun(
      tag: LoadingTag.profiles,
      () => _download(Profile.normal(label: label, url: link)),
      title: currentAppLocalizations.addProfile,
    );
    if (profile != null) {
      putProfile(profile);
    }
  }

  /// Ids are taken up front so the list keeps the order of [links].
  Future<void> addProfilesFromLinks(List<String> links) async {
    _showProfiles();
    await globalState.batchRun(
      [for (final link in links) Profile.normal(url: link)],
      (profile) async => putProfile(await _download(profile)),
      concurrency: maxConcurrentImports,
      tag: LoadingTag.profiles,
    );
  }

  Future<Profile> _download(Profile profile) =>
      profile.update(validate: _validateProfile);

  Future<void> addProfileFormQrCode() async {
    final url = await globalState.safeRun(picker.pickerConfigQRCode);
    if (url == null) return;
    unawaited(addProfileFromLink(url));
  }

  Future<void> _deleteFiles(int profileId) async {
    await File(await appPath.getProfilePath('$profileId')).safeDelete();
    await File(await appPath.getSingBoxOverridePath(profileId)).safeDelete();
    await File(await appPath.getSingBoxExtendPath(profileId)).safeDelete();
  }
}
