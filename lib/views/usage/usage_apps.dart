import 'package:mew_box/common/common.dart';
import 'package:mew_box/database/usage.dart';
import 'package:mew_box/providers/usage.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/views/dashboard/style.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'usage.dart';

/// Each app's traffic today and over the last 7 and 30 days.
class UsageAppsView extends ConsumerWidget {
  const UsageAppsView({super.key});

  static Future<void> clear(BuildContext context) async {
    final l = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l.usageClear,
      message: TextSpan(text: l.usageClearTip),
      confirmText: l.usageClear,
      destructive: true,
    );
    if (confirmed == true) {
      await usageDatabase.clear();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final now = DateTime.now();
    final state = ref.watch(
      usageAppTotalsProvider(DateTime(now.year, now.month, now.day)),
    );
    final apps = state.value;
    return Scaffold(
      title: l.usageAppTraffic,
      actions: [
        IconButton(
          tooltip: l.usageClear,
          onPressed: () => clear(context),
          icon: const GlyphIcon(AppGlyphs.delete),
        ),
      ],
      body: NullStatusSwitcher(
        isLoading: apps == null && !state.hasError,
        isEmpty: apps != null && apps.isEmpty,
        nullStatus: NullStatus(
          label: l.noData,
          illustration: NullStatusIllustration.data,
        ),
        child: state.hasError
            ? NullStatus(
                label: l.error,
                description: '${state.error}',
                illustration: NullStatusIllustration.error,
              )
            : apps == null
            ? const SizedBox.shrink()
            : _List(apps: apps),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.apps});

  final List<UsageAppTotal> apps;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: context.listInsets.page(
            top: context.contentTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: ListHeader(
                  atTop: true,
                  title: l.usageLastDays(usageAppMonth),
                ),
              ),
              generateSliverSection<UsageAppTotal>(
                atTop: true,
                items: apps,
                itemBuilder: (app) =>
                    UsageAppRow(key: ValueKey(app.name), app: app),
              ),
              SliverToBoxAdapter(
                child: ListFooter(
                  text: l.usageKeptDays(usageKeepDays),
                  last: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class UsageAppRow extends ConsumerWidget {
  const UsageAppRow({super.key, required this.app});

  final UsageAppTotal app;

  static const _verticalPadding = 11.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final name = usageItemName(context, ref, UsageDimension.app, app.name);
    final mark = UsageAppMark(name: app.name, shown: name);
    return DecorationListItem(
      minVerticalPadding: _verticalPadding,
      minHeight: mark.visibleSize(context) + 2 * _verticalPadding,
      leading: mark,
      title: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Text(
            dashboardTraffic(app.month),
            style: context.listValueStyle.toTabular,
          ),
        ],
      ),
      subtitle: Text(
        '${l.usageToday} ${dashboardTraffic(app.today)} · '
        '${l.usageLastDays(usageAppWeek)} ${dashboardTraffic(app.week)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.listCaptionStyle.toTabular,
      ),
    );
  }
}
