import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/core_features.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:mew_box/views/config/dns.dart';
import 'package:mew_box/views/config/filters.dart';
import 'package:mew_box/views/config/icon_sets.dart';
import 'package:mew_box/views/config/mitm.dart';
import 'package:mew_box/views/config/mitm_modules.dart';
import 'package:mew_box/views/config/network.dart';
import 'package:mew_box/views/config/providers.dart';
import 'package:mew_box/views/config/scripts.dart';
import 'package:mew_box/views/config/tailscale.dart';
import 'package:mew_box/views/profiles/custom/custom_proxies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rules.dart';

class AdvancedConfigView extends ConsumerWidget {
  const AdvancedConfigView({super.key, this.isAndroid});

  final bool? isAndroid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final isAndroid = this.isAndroid ?? system.isAndroid;
    final features = ref.watch(coreFeaturesProvider);
    final editors = features.clashEditors;
    final items = [
      ListItem.open(
        title: Text(appLocalizations.network),
        leading: const GlyphIcon(AppGlyphs.key),
        widget: BaseScaffold(
          title: appLocalizations.network,
          body: const NetworkListView(),
        ),
      ),
      if (editors) ...[
        ListItem.open(
          title: const Text('DNS'),
          leading: const GlyphIcon(AppGlyphs.dns),
          widget: const DnsView(),
        ),
        ListItem.open(
          title: Text(appLocalizations.addedRules),
          leading: const GlyphIcon(AppGlyphs.rules),
          widget: const AddedRulesView(),
        ),
        ListItem.open(
          title: Text(appLocalizations.script),
          leading: const GlyphIcon(AppGlyphs.code),
          widget: const ScriptsView(),
        ),
      ],
    ];
    final customItems = [
      if (editors) ...[
        ListItem.open(
          title: Text(appLocalizations.proxies),
          leading: const GlyphIcon(AppGlyphs.proxies),
          widget: const CustomProxiesView(),
        ),
        ListItem.open(
          title: Text(appLocalizations.ruleProviders),
          leading: const GlyphIcon(AppGlyphs.resources),
          widget: const ClashProvidersView(),
        ),
        ListItem.open(
          title: Text(appLocalizations.filters),
          leading: const GlyphIcon(AppGlyphs.filter),
          widget: const FiltersView(),
        ),
      ],
      ListItem.open(
        title: Text(appLocalizations.iconSets),
        leading: const GlyphIcon(AppGlyphs.photos),
        widget: const IconSetsView(),
      ),
    ];
    return Scaffold(
      title: appLocalizations.advancedConfig,
      isLoading: ref.watch(loadingProvider(LoadingTag.mitm)),
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          generateSection(items: items),
          generateSection(
            title: appLocalizations.meshNetworks,
            items: const [TailscaleEntry()],
          ),
          generateSection(
            title: appLocalizations.customResources,
            last: !features.mitm,
            items: customItems,
          ),
          if (features.mitm)
            generateSection(
              title: appLocalizations.mitm,
              footer: isAndroid ? appLocalizations.mitmAndroidRootDesc : null,
              last: true,
              items: [
                const MitmEnableItem(),
                const MitmModulesItem(),
                const MitmHostnameItem(),
                ListItem.open(
                  title: Text(appLocalizations.options),
                  leading: const GlyphIcon(AppGlyphs.sliders),
                  widget: MitmOptionsView(isAndroid: isAndroid),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
