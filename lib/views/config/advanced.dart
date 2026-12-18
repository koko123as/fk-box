import 'package:mew_box/common/common.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:mew_box/views/config/added_rules.dart';
import 'package:mew_box/views/config/custom_proxies.dart';
import 'package:mew_box/views/config/dns.dart';
import 'package:mew_box/views/config/icon_sets.dart';
import 'package:mew_box/views/config/network.dart';
import 'package:mew_box/views/config/rule_sets.dart';
import 'package:mew_box/views/config/scripts.dart';
import 'package:mew_box/views/config/tailscale.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdvancedConfigView extends StatelessWidget {
  const AdvancedConfigView({super.key});

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return Scaffold(
      title: appLocalizations.advancedConfig,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              ListItem.open(
                title: Text(appLocalizations.network),
                leading: const GlyphIcon(AppGlyphs.key),
                widget: BaseScaffold(
                  title: appLocalizations.network,
                  body: const NetworkListView(),
                ),
              ),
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
            ],
          ),
          Consumer(
            builder: (_, ref, _) => ref.watch(tailnetEnabledProvider)
                ? generateSection(
                    title: appLocalizations.meshNetworks,
                    items: const [TailscaleEntry()],
                  )
                : const SizedBox.shrink(),
          ),
          generateSection(
            title: appLocalizations.customResources,
            last: true,
            items: [
              ListItem.open(
                title: Text(appLocalizations.proxies),
                leading: const GlyphIcon(AppGlyphs.proxies),
                widget: const CustomProxiesView(),
              ),
              ListItem.open(
                title: Text(appLocalizations.ruleSets),
                leading: const GlyphIcon(AppGlyphs.resources),
                widget: const RuleSetsView(),
              ),
              ListItem.open(
                title: Text(appLocalizations.iconSets),
                leading: const GlyphIcon(AppGlyphs.photos),
                widget: const IconSetsView(),
              ),
              ListItem.open(
                title: Text(appLocalizations.script),
                leading: const GlyphIcon(AppGlyphs.code),
                widget: const ScriptsView(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
