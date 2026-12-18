import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/api/dto.dart' show DnsEntry;
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'connection_filters.dart';
import 'dns_query_detail.dart';
import 'record_feed.dart';

/// One DNS query the core answered, as the requests page lists it.
@immutable
class DnsQuery {
  final String domain;
  final String type;
  final bool cached;
  final List<String> answers;
  final String rcode;
  final String error;
  final int delay;
  final DateTime time;

  const DnsQuery({
    required this.domain,
    required this.type,
    this.cached = false,
    this.answers = const [],
    this.rcode = '',
    this.error = '',
    this.delay = 0,
    required this.time,
  });

  factory DnsQuery.of(DnsEntry entry) => DnsQuery(
    domain: entry.domain,
    type: entry.type,
    cached: entry.cached,
    answers: entry.answers,
    rcode: entry.rcode,
    error: entry.error,
    delay: entry.delay,
    time: DateTime.fromMillisecondsSinceEpoch(entry.time),
  );

  bool get hasFailureRcode => rcode.isNotEmpty && rcode != 'NOERROR';

  bool get isFailed => error.isNotEmpty || hasFailureRcode;

  String get summary => error.isNotEmpty
      ? error
      : hasFailureRcode
      ? rcode
      : answers.join(', ');

  List<String> get searchFields => [domain, type, rcode, error, ...answers];
}

enum DnsField implements RecordField<DnsQuery> {
  domain,
  type;

  @override
  String get label => switch (this) {
    DnsField.domain => currentAppLocalizations.domain,
    DnsField.type => 'DNS',
  };

  @override
  Iterable<String> valuesOf(DnsQuery dnsQuery) => switch (this) {
    DnsField.domain => [dnsQuery.domain],
    DnsField.type => [dnsQuery.type],
  };
}

enum DnsStatus { all, failed, cached }

extension DnsStatusExt on DnsStatus {
  bool holds(DnsQuery dnsQuery) => switch (this) {
    DnsStatus.all => true,
    DnsStatus.failed => dnsQuery.isFailed,
    DnsStatus.cached => dnsQuery.cached,
  };

  String get label => switch (this) {
    DnsStatus.all => currentAppLocalizations.connectionsAll,
    DnsStatus.failed => currentAppLocalizations.connectionsFailed,
    DnsStatus.cached => currentAppLocalizations.cache,
  };

  String emptyLabel(AppLocalizations appLocalizations) => switch (this) {
    DnsStatus.all => appLocalizations.nullTip('DNS'),
    DnsStatus.failed => appLocalizations.nullTip(appLocalizations.failureDns),
    DnsStatus.cached => appLocalizations.nullTip(appLocalizations.cache),
  };
}

/// Holds the shown queries still, but for the oldest, while not following.
class DnsQueryFeed extends RecordFeed<DnsQuery> {
  DnsQueryFeed() : super((dnsQuery) => dnsQuery.searchFields);

  List<DnsQuery>? _waiting;

  void offer(List<DnsQuery> dnsQueries) {
    if (holdsNew) {
      _waiting = dnsQueries;
      return;
    }
    _waiting = null;
    items = following
        ? dnsQueries
        : retainTrimmedHead(items, dnsQueries, maxDnsQueriesLength * 2);
  }

  @override
  void release() {
    if (_waiting case final waiting?) {
      offer(waiting);
    }
  }
}

typedef DnsFilterController = ConditionFilterController<DnsQuery, DnsStatus>;

DnsFilterController dnsFilters() => ConditionFilterController(
  facets: const [],
  statuses: DnsStatus.values,
  fields: DnsField.values,
  labelOf: (status) => status.label,
  statusHolds: (status, item) => status.holds(item),
  showsText: (count) => count,
  valuesInText: (field) => field,
  conditionTip: () => currentAppLocalizations.conditionTip,
  fieldOf: (kind) => null,
);

/// The DNS queries in [feed] under the minute they were made in, following
/// the newest.
class DnsQueryList extends StatelessWidget {
  final DnsQueryFeed feed;
  final DnsFilterController filters;
  final ScrollController scrollController;
  final ValueListenable<DnsQuery?> selected;
  final ValueChanged<DnsQuery> onSelect;
  final VoidCallback onFollow;

  const DnsQueryList({
    super.key,
    required this.feed,
    required this.filters,
    required this.scrollController,
    required this.selected,
    required this.onSelect,
    required this.onFollow,
  });

  void _onlyDomain(String domain) => filters.onlyCondition(
    RecordCondition(DnsField.domain, domain, match: ConditionMatch.equals),
  );

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return ListenableBuilder(
      listenable: Listenable.merge([feed, filters]),
      builder: (context, _) {
        final dnsQueries = filters.apply(feed.shown);
        return RecordFeedView<DnsQuery>(
          rows: GroupedMinuteRows(
            recordMinuteGroups(
              dnsQueries,
              (dnsQuery) => dnsQuery.time,
              DateTime.now(),
            ),
            ObjectKey.new,
          ),
          isEmpty: dnsQueries.isEmpty,
          isSearching: feed.isSearching || filters.narrowsPastStatus,
          nullStatus: NullStatus(
            label: filters.status.emptyLabel(appLocalizations),
            illustration: NullStatusIllustration.data,
          ),
          controller: scrollController,
          hintAt: (fraction) => dnsQueries.isEmpty
              ? ''
              : dnsQueries[(fraction * (dnsQueries.length - 1)).round()]
                    .time
                    .showFull,
          following: feed.following,
          onStopFollowing: () => feed.following = false,
          onFollow: onFollow,
          onHover: (hovered) => feed.hovered = hovered,
          itemBuilder: (dnsQuery) => MemoBuilder(
            inputs: [dnsQuery, selected, onSelect],
            builder: (_) => RecordSelected(
              selected: selected,
              holds: (selected) => identical(selected, dnsQuery),
              builder: (context, selected) => DnsQueryRow(
                dnsQuery: dnsQuery,
                selected: selected,
                onPressed: () => onSelect(dnsQuery),
                onOnlyDomain: _onlyDomain,
              ),
            ),
          ),
        );
      },
    );
  }
}

class DnsQueryRow extends StatelessWidget {
  final DnsQuery dnsQuery;
  final bool selected;
  final VoidCallback onPressed;
  final ValueChanged<String>? onOnlyDomain;

  const DnsQueryRow({
    super.key,
    required this.dnsQuery,
    required this.onPressed,
    this.selected = false,
    this.onOnlyDomain,
  });

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final secondary = colorScheme.onSurfaceVariant;
    final failed = dnsQuery.isFailed;
    final row = DecorationListItem(
      isSelected: selected,
      leading: LabelWell(label: dnsQuery.type),
      title: Text(
        dnsQuery.domain,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyle.subheadline.of(context),
      ),
      subtitle: DefaultTextStyle.merge(
        style: AppTextStyle.caption1
            .of(context)
            .toTabular
            .copyWith(color: secondary),
        child: RecordLabelLine(
          underTitle: true,
          text: failed ? '' : dnsQuery.summary,
          labels: [
            if (failed)
              RecordLabel(
                label: dnsFailureTitle(appLocalizations, dnsQuery),
                tone: RecordTone.error,
              ),
            if (dnsQuery.cached) RecordLabel(label: appLocalizations.cache),
          ],
        ),
      ),
      trailing: Text(
        '${dnsQuery.delay} ms',
        style: AppTextStyle.footnote
            .of(context)
            .toTabular
            .copyWith(color: secondary),
      ),
      onPressed: onPressed,
    );
    return ContextMenuRegion(
      menuBuilder: (context) =>
          dnsQueryMenuItems(context, dnsQuery, onOnlyDomain: onOnlyDomain),
      child: selected ? RecordSelectedRow(child: row) : row,
    );
  }
}
