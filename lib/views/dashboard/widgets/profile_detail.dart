import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/views/profiles/preview.dart';
import 'package:mew_box/views/profiles/profiles.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

const _statSpacing = 8.0;

void showProfileDetailSheet(BuildContext context) {
  showNestedSheet<void>(context, builder: (_) => const ProfileDetailSheet());
}

void showProfilesSheet(BuildContext context) {
  showNestedSheet<void>(
    context,
    builder: (_) => const ProfilesView(picker: true),
  );
}

({String md5, ConfigCounts counts})? _countsCache;

// A decoded document takes many times its size.
const _maxCountedConfigBytes = 8 << 20;

ConfigCounts? _cachedCounts() {
  if (globalState.lastConfigCounts case final counts?) {
    return counts;
  }
  final cache = _countsCache;
  final md5 = globalState.lastConfigMd5;
  return cache != null && cache.md5 == md5 ? cache.counts : null;
}

ConfigCounts? _countConfigFile(String path) {
  final file = File(path);
  if (file.lengthSync() > _maxCountedConfigBytes) {
    return null;
  }
  final config = jsonDecode(file.readAsStringSync());
  return configCountsOf(config is Map ? config : const {});
}

/// Parsed in an isolate: a large profile takes far longer than a frame.
Future<ConfigCounts?> _loadCounts() async {
  if (_cachedCounts() case final counts?) {
    return counts;
  }
  final md5 = globalState.lastConfigMd5;
  final counts = await compute(_countConfigFile, await appPath.configFilePath);
  if (md5 != null && counts != null) {
    _countsCache = (md5: md5, counts: counts);
  }
  return counts;
}

mixin ConfigCountsWatch<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  ConfigCounts? configCounts = _cachedCounts();
  bool configCountsFailed = false;
  var _generation = 0;

  @override
  void initState() {
    super.initState();
    if (configCounts == null) {
      unawaited(_reloadCounts());
    }
  }

  Future<void> _reloadCounts() async {
    final generation = ++_generation;
    ConfigCounts? counts;
    var failed = false;
    try {
      counts = await _loadCounts();
    } catch (error) {
      commonPrint.log('read applied config error: $error');
      failed = true;
    }
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      configCounts = counts ?? configCounts;
      configCountsFailed = failed || counts == null;
    });
  }

  /// Called from build: groups refresh after every applied setup.
  void watchConfigCounts() {
    ref.listen(groupsProvider, (_, _) {
      final cached = _cachedCounts();
      if (cached == null) {
        unawaited(_reloadCounts());
      } else if (cached != configCounts) {
        _generation++;
        setState(() {
          configCounts = cached;
          configCountsFailed = false;
        });
      }
    });
  }
}

class ProfileDetailSheet extends ConsumerStatefulWidget {
  const ProfileDetailSheet({super.key});

  @override
  ConsumerState<ProfileDetailSheet> createState() => _ProfileDetailSheetState();
}

class _ProfileDetailSheetState extends ConsumerState<ProfileDetailSheet>
    with ConfigCountsWatch<ProfileDetailSheet> {
  void _handlePreview(Profile profile) {
    unawaited(
      pushNestedPage<void>(context, PreviewProfileView(profile: profile)),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchConfigCounts();
    final profile = ref.watch(currentProfileProvider);
    if (profile == null) {
      return const SizedBox.shrink();
    }
    final isUpdating = ref.watch(isUpdatingProvider(profile.updatingKey));
    final scripts = ref.watch(scriptsProvider).value ?? const <Script>[];
    final appLocalizations = context.appLocalizations;
    final subscriptionInfo = profile.subscriptionInfo;
    return Scaffold(
      title: profile.realLabel,
      iconActions: [
        if (profile.type == ProfileType.url)
          IconButtonData(
            glyph: AppGlyphs.sync,
            tooltip: appLocalizations.sync,
            isLoading: isUpdating,
            onPressed: () => syncProfile(ref, profile),
          ),
        IconButtonData(
          glyph: AppGlyphs.eye,
          tooltip: appLocalizations.runtimeConfig,
          onPressed: () => _handlePreview(profile),
        ),
      ],
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: context.listInsets.page().copyWith(
              top: context.contentTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverList.list(
                  children: [
                    _StatsGrid(stats: configCounts, failed: configCountsFailed),
                    if (subscriptionInfo != null && subscriptionInfo.total > 0)
                      generateSection(
                        title: appLocalizations.subscriptionInfo,
                        items: [
                          ListItem(
                            title: SubscriptionInfoView(
                              subscriptionInfo: subscriptionInfo,
                            ),
                          ),
                        ],
                      ),
                    generateSection(
                      title: appLocalizations.profile,
                      items: [
                        _InfoRow(
                          label: appLocalizations.lastUpdated,
                          value: LastUpdateTimeText(
                            lastUpdateDate: profile.lastUpdateDate,
                          ),
                        ),
                        _ScriptRow(profile: profile, scripts: scripts),
                      ],
                      footer: appLocalizations.extendScriptDesc,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats, required this.failed});

  final ConfigCounts? stats;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final stats = this.stats;
    final tiles = [
      (appLocalizations.proxyGroup, stats?.groups),
      (appLocalizations.proxies, stats?.proxies),
      (appLocalizations.rules, stats?.rules),
      (appLocalizations.ruleSets, stats?.ruleSets),
    ];
    Widget rowOf(Iterable<(String, int?)> pair) {
      return Row(
        spacing: _statSpacing,
        children: [
          for (final (label, value) in pair)
            Expanded(
              child: _StatTile(
                label: label,
                value: value?.toString() ?? (failed ? '-' : null),
              ),
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: infoSectionContentGap),
      child: Column(
        spacing: _statSpacing,
        children: [rowOf(tiles.take(2)), rowOf(tiles.skip(2))],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.listInsets.leading,
        vertical: listRowVerticalPadding,
      ),
      decoration: ShapeDecoration(
        color: context.raisedSurfaceLevel.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            value ?? '0',
            maxLines: 1,
            style: AppTextStyle.title2
                .of(context, emphasized: true)
                .copyWith(color: colorScheme.onSurface),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return ListItem(
      title: Text(label),
      trailing: DefaultTextStyle.merge(
        style: AppTextStyle.subheadline
            .of(context)
            .copyWith(color: context.colorScheme.onSurfaceVariant),
        child: value,
      ),
    );
  }
}

/// Picks the script the profile's run passes its config through.
class _ScriptRow extends ConsumerWidget {
  const _ScriptRow({required this.profile, required this.scripts});

  final Profile profile;
  final List<Script> scripts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final labels = {for (final script in scripts) script.id: script.label};
    final current = labels.containsKey(profile.scriptId)
        ? profile.scriptId
        : null;
    return ListItem<int?>.options(
      title: Text(appLocalizations.extendScript),
      options: [null, ...labels.keys],
      sectionStarts: {...labels.keys.take(1)},
      value: current,
      textBuilder: (id) => labels[id] ?? appLocalizations.none,
      onChanged: (id) =>
          ref.read(scriptsActionProvider.notifier).useScript(profile.id, id),
    );
  }
}
