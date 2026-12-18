import 'package:mew_box/common/common.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'dns_queries.dart';
import 'tracker_clock.dart';

void showDnsQueryDetail(BuildContext context, DnsQuery dnsQuery) {
  showNestedSheet<void>(
    context,
    builder: (_) => DnsQueryDetailSheet(dnsQuery: dnsQuery),
  );
}

class DnsQueryDetailSheet extends StatelessWidget {
  final DnsQuery dnsQuery;

  const DnsQueryDetailSheet({super.key, required this.dnsQuery});

  @override
  Widget build(BuildContext context) => DetailSheet(
    title: context.appLocalizations.details('DNS'),
    menu: Builder(
      builder: (context) =>
          DetailMenuButton(items: () => dnsQueryMenuItems(context, dnsQuery)),
    ),
    child: TrackerClock(
      child: DnsQueryDetailView(dnsQuery: dnsQuery, showsMenu: false),
    ),
  );
}

String dnsFailureTitle(AppLocalizations appLocalizations, DnsQuery dnsQuery) {
  final error = dnsQuery.error;
  if (error.contains('deadline exceeded')) {
    return appLocalizations.failureDns;
  }
  return switch (dnsQuery.rcode) {
    'NXDOMAIN' || 'SERVFAIL' || 'REFUSED' => dnsQuery.rcode,
    _ => appLocalizations.failureDns,
  };
}

/// The query has no tabs, which would stand between its head and its
/// first section.
const _headerGap = 24.0;

class DnsQueryDetailView extends StatelessWidget {
  final DnsQuery dnsQuery;

  /// Off where a sheet's bar holds the menu.
  final bool showsMenu;

  const DnsQueryDetailView({
    super.key,
    required this.dnsQuery,
    this.showsMenu = true,
  });

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final failed = dnsQuery.isFailed;
    final answers = dnsQuery.answers;
    final fields = [
      DetailRow.text(title: 'DNS', value: dnsQuery.type),
      DetailRow.text(
        title: appLocalizations.cache,
        value: dnsQuery.cached ? appLocalizations.cache : appLocalizations.no,
      ),
      if (dnsQuery.rcode.isNotEmpty)
        DetailRow(
          title: appLocalizations.failureDns,
          copyText: dnsQuery.rcode,
          value: Text(
            dnsQuery.rcode,
            style: dnsQuery.hasFailureRcode
                ? TextStyle(color: context.colorScheme.error)
                : null,
          ),
        ),
    ];
    final margin = context.listInsets.margin;
    return ListTextScope(
      scale: ListTextScale.compact,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              margin,
              context.contentTopPadding,
              margin,
              margin + context.bottomInset,
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: _headerGap),
                    child: _DnsQueryHeader(
                      dnsQuery: dnsQuery,
                      showsMenu: showsMenu,
                    ),
                  ),
                ),
                if (failed)
                  SliverToBoxAdapter(
                    child: generateSection(
                      title: appLocalizations.error,
                      atTop: true,
                      items: [
                        DetailRow.stacked(
                          leading: GlyphIcon(
                            AppGlyphs.error,
                            color: context.colorScheme.error,
                          ),
                          title: dnsFailureTitle(appLocalizations, dnsQuery),
                          value: dnsQuery.error.isNotEmpty
                              ? dnsQuery.error
                              : dnsQuery.rcode,
                          copyable: true,
                        ),
                      ],
                    ),
                  ),
                SliverToBoxAdapter(
                  child: generateSection(
                    title: '${appLocalizations.answers} ${answers.length}',
                    atTop: !failed,
                    items: [
                      for (final answer in answers) _AnswerRow(answer: answer),
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: generateSection(
                    title: 'DNS',
                    atTop: !failed && answers.isEmpty,
                    items: fields,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

List<PopupMenuItem> dnsQueryMenuItems(
  BuildContext context,
  DnsQuery dnsQuery, {
  ValueChanged<String>? onOnlyDomain,
}) {
  final appLocalizations = context.appLocalizations;
  final domain = dnsQuery.domain;
  return [
    copyMenuItem(appLocalizations.domain, domain),
    if (dnsQuery.answers.isNotEmpty)
      copyMenuItem(appLocalizations.answers, dnsQuery.answers.join('\n')),
    if (onOnlyDomain != null)
      PopupMenuItem(
        glyph: AppGlyphs.filter,
        label: appLocalizations.domain,
        section: const PopupMenuSection(),
        onPressed: () => onOnlyDomain(domain),
      ),
  ];
}

class _DnsQueryHeader extends StatelessWidget {
  final DnsQuery dnsQuery;
  final bool showsMenu;

  const _DnsQueryHeader({required this.dnsQuery, required this.showsMenu});

  @override
  Widget build(BuildContext context) {
    return DetailHeader(
      well: (size) => LabelWell(label: dnsQuery.type, size: size),
      title: dnsQuery.domain,
      subtitle: RecordLabelLine(
        labels: [
          RecordLabel(label: dnsQuery.time.showTime),
          RecordLabel(label: '${dnsQuery.delay} ms'),
        ],
      ),
      actions: [
        if (showsMenu)
          DetailMenuButton(items: () => dnsQueryMenuItems(context, dnsQuery)),
      ],
    );
  }
}

class _AnswerRow extends StatelessWidget {
  final String answer;

  const _AnswerRow({required this.answer});

  @override
  Widget build(BuildContext context) {
    return DecorationListItem(
      onPressed: () => dialogs.copy(answer),
      title: Text(
        answer,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle().toTabular,
      ),
    );
  }
}
