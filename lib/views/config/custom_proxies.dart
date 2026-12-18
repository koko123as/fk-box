import 'dart:async';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'advanced_editor.dart';

const _proxies = SingBoxAdvancedSection.proxies;

/// FlClash's custom proxies as sing-box outbounds and endpoints every profile
/// runs with, written as JSON as the profile's own are.
class CustomProxiesView extends ConsumerStatefulWidget {
  const CustomProxiesView({super.key});

  @override
  ConsumerState<CustomProxiesView> createState() => _CustomProxiesViewState();
}

class _CustomProxiesViewState extends ConsumerState<CustomProxiesView>
    with SingBoxAdvancedEditor<CustomProxiesView> {
  @override
  SingBoxAdvancedSection get section => _proxies;

  Iterable<Widget> _buildEntries(BuildContext context, String key) sync* {
    final title = key == 'outbounds'
        ? context.appLocalizations.extendOutbounds
        : context.appLocalizations.extendEndpoints;
    final addition = key == 'outbounds'
        ? SingBoxAddition.outbounds
        : SingBoxAddition.endpoints;
    for (final item in advanced?.objects(_proxies, key) ?? const []) {
      final tag = item['tag'];
      final type = item['type'];
      yield ListItem(
        title: Text(tag is String ? tag : '-'),
        trailing: valueText(context, type is String ? type : ''),
        onTap: () => editJson(title, key, addition),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final entries = [
      ..._buildEntries(context, 'outbounds'),
      ..._buildEntries(context, 'endpoints'),
    ];
    return Scaffold(
      title: appLocalizations.proxies,
      isLoading: advanced == null,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          buildSwitch(context),
          generateSection(
            items: [
              ListItem.toggle(
                title: Text(appLocalizations.joinSelectors),
                value: advanced?.value(_proxies, 'join_selectors') == true,
                onChanged: advanced == null
                    ? null
                    : (value) => unawaited(put('join_selectors', value)),
              ),
            ],
            footer: appLocalizations.customProxiesDesc,
          ),
          generateSection(title: appLocalizations.proxies, items: entries),
          generateSection(
            title: appLocalizations.editAsJson,
            last: true,
            items: [
              buildJsonRow(
                context,
                title: appLocalizations.extendOutbounds,
                key: 'outbounds',
                addition: SingBoxAddition.outbounds,
              ),
              buildJsonRow(
                context,
                title: appLocalizations.extendEndpoints,
                key: 'endpoints',
                addition: SingBoxAddition.endpoints,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
