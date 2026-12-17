import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/features/features.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_hosts.dart';
import 'capture_overview.dart';
import 'requests_connections.dart';
import 'requests_detail_pane.dart';
import 'requests_memory.dart';

/// Every connection of this run, open or closed, newest first. The log the
/// Core's events keep is shown as it changes; polling the open connections
/// adds their speeds and settles what the events missed.
class RequestsView extends ConsumerStatefulWidget {
  final ScrollController? scrollController;

  /// What the page opens on, in place of what was last picked on it.
  final RequestsEntry? entry;

  const RequestsView({super.key, this.scrollController, this.entry});

  @override
  ConsumerState<RequestsView> createState() => _RequestsViewState();
}

class _RequestsViewState extends ConsumerState<RequestsView>
    with
        WidgetsBindingObserver,
        ActivePollingMixin<RequestsView>,
        RouteMotionHoldMixin<RequestsView> {
  late final ConnectionsSegmentController _connections;

  ScrollController? _ownScrollController;
  late final Widget _list = ConnectionsSegmentList(
    controller: _connections,
    scrollController:
        widget.scrollController ??
        (_ownScrollController = sheetScrollController(context)),
  );

  BuildContext? _sheet;

  /// Whether the detail stands beside the list rather than in a sheet.
  var _split = false;

  @override
  void initState() {
    super.initState();
    _connections = ConnectionsSegmentController(
      ref: ref,
      entry: widget.entry,
      isMounted: () => mounted,
      isShowing: () => isPageActive,
      updateWhenRouteSettled: (update) =>
          updateWhenRouteSettled(update, key: #connections),
      onSelectionGone: _closeSheet,
    );
  }

  @override
  void dispose() {
    _ownScrollController?.dispose();
    _connections.dispose();
    super.dispose();
  }

  @override
  Duration get pollInterval => const Duration(seconds: 1);

  @override
  Future<void> poll(PollGuard isCurrent) async {
    _connections.poll();
  }

  @override
  void didActivatePage() =>
      updateWhenRouteSettled(_connections.catchUpIfBehind);

  void _showSelected() {
    if (!_split && _sheet == null) {
      _openSheet();
    }
  }

  void _select(TrackerInfo trackerInfo) {
    if (_connections.select(trackerInfo, split: _split)) {
      _showSelected();
    }
  }

  /// The selection, which closing the sheet drops.
  Future<void> _openSheet() async {
    await showNestedSheet<void>(
      context,
      builder: (context) {
        _sheet = context;
        return RequestsDetailSheet(
          menuActions: _connections.menuActions,
          selected: _connections.selected,
          rows: _connections.rows,
          detailTitle: connectionDetailTitle(context),
        );
      },
    );
    _sheet = null;
    if (mounted && !_split) {
      _connections.clearSelection();
    }
  }

  void _closeSheet() {
    final sheet = _sheet;
    if (sheet != null && sheet.mounted) {
      SheetProvider.of(sheet)?.nestedNavigatorPop?.call();
    }
  }

  List<PopupMenuItem> _buildMenuItems({required bool hasActive}) {
    final appLocalizations = context.appLocalizations;
    return [
      PopupMenuItem(
        label: appLocalizations.closeActiveConnections,
        danger: true,
        onPressed: hasActive
            ? () => _connections.closeActiveConnections(appLocalizations)
            : null,
      ),
      PopupMenuItem(
        label: appLocalizations.clearDnsCache,
        onPressed: () => _connections.clearDnsCache(appLocalizations),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final hasActive = ref.watch(
      requestsProvider.select((log) => log.activeCount > 0),
    );
    final mobile = ViewScope.isMobileOf(context);
    return TrackerMenuScope(
      actions: _connections.menuActions,
      child: TrackerClock(
        child: WidthBuilder(
          builder: (context, width) {
            final split = !mobile && width >= RequestsSplitLayout.minWidth;
            if (split != _split) {
              _split = split;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _settleDetail(),
              );
            }
            return _buildPage(
              _list,
              mobile: mobile,
              split: split,
              hasActive: hasActive,
            );
          },
        ),
      ),
    );
  }

  /// The selection moves between the sheet and the pane as the page's width
  /// crosses where the pane fits.
  void _settleDetail() {
    if (!mounted) {
      return;
    }
    if (_split) {
      _closeSheet();
      return;
    }
    if (_connections.selected.value != null && _sheet == null) {
      _openSheet();
    }
  }

  Widget _buildPage(
    Widget body, {
    required bool mobile,
    required bool split,
    required bool hasActive,
  }) {
    final list = mobile
        ? body
        : TrackerSelection(
            selected: _connections.selected,
            onSelect: _select,
            child: body,
          );
    final header = _RequestsHeader(filters: _connections.filters);
    return Scaffold(
      title: PageLabel.requests.label,
      searchState: AppBarSearchState(onSearch: _connections.search),
      header: split ? null : header,
      menuItems: _buildMenuItems(hasActive: hasActive),
      body: split
          ? RequestsSplitLayout(
              header: header,
              list: list,
              detail: RequestsDetailPane(
                selected: _connections.selected,
                rows: _connections.rows,
                detailTitle: connectionDetailTitle(context),
                top: _headerTop,
                overview: CaptureOverview(
                  filter: HostFilter<TrackerInfo>(
                    _connections.filters,
                    ConnectionField.host,
                  ),
                ),
              ),
            )
          : list,
    );
  }
}

class _RequestsHeader extends StatelessWidget {
  final ConnectionFilterController filters;

  const _RequestsHeader({required this.filters});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: _headerTop, bottom: 4),
      child: ConditionFilterRow(
        controller: filters,
        order: (context) => connectionOrderButton(context, filters),
      ),
    );
  }
}

const _headerTop = 4.0;
