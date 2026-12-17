part of 'memory_info.dart';

class MemoryDetailSheet extends ConsumerStatefulWidget {
  const MemoryDetailSheet({
    super.key,
    required this.coreInProcess,
    @visibleForTesting this.memoryReader,
  });

  final bool coreInProcess;
  final MemoryReader? memoryReader;

  @override
  ConsumerState<MemoryDetailSheet> createState() => _MemoryDetailSheetState();
}

class _MemoryDetailSheetState extends ConsumerState<MemoryDetailSheet>
    with
        WidgetsBindingObserver,
        ActivePollingMixin<MemoryDetailSheet>,
        _MemoryPolling<MemoryDetailSheet>,
        RouteMotionHoldMixin<MemoryDetailSheet> {
  bool _stale = false;

  @override
  void invalidateSample() {
    if (_stale) setState(() => _stale = false);
  }

  @override
  Future<void> poll(PollGuard isCurrent) async {
    final reading = await readMemory(
      isCurrent,
      widget.memoryReader,
      coreInProcess: widget.coreInProcess,
      view: StatsView.detail,
    );
    if (!isCurrent()) {
      return;
    }
    updateWhenRouteSettled(() {
      if (!isCurrent()) {
        return;
      }
      if (reading == null) {
        if (!_stale) {
          setState(() => _stale = true);
        }
        return;
      }
      history.publish(reading);
      if (_stale) setState(() => _stale = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final (snapshot, diagnostics) = ref.watch(
      _historyProvider.select((view) => (view.current, view.diagnostics)),
    );
    final status = ref.watch(_memoryCoreStatusProvider);
    return Scaffold(
      title: appLocalizations.memoryInfo,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          _MemoryOverview(
            bytes: snapshot?.total,
            parts: widget.coreInProcess
                ? null
                : _memoryParts(context, snapshot, status),
          ),
          ...switch (status) {
            CoreStatus.connected => _memoryRows(context, diagnostics),
            CoreStatus.connecting => [
              generateGroup([
                ListItem(title: Text(appLocalizations.coreStarting)),
              ]),
            ],
            CoreStatus.disconnected => [
              generateGroup([
                ListItem(title: Text(appLocalizations.memoryCoreNotRunning)),
              ]),
            ],
          },
          if (_stale)
            ListFooter(
              text: snapshot == null
                  ? appLocalizations.updateFailed
                  : appLocalizations.memoryStale,
            ),
        ],
      ),
    );
  }
}

class _MemoryOverview extends StatelessWidget {
  const _MemoryOverview({required this.bytes, required this.parts});

  final int? bytes;
  final List<_MemoryPart>? parts;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final total = bytes?.traffic;
    final desktop = DashboardDensity.of(MediaQuery.sizeOf(context)).isDesktop;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.listInsets.leading,
      ).copyWith(top: infoSectionContentGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appLocalizations.total,
            style: AppTextStyle.headline
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                total?.value ?? _pendingValue,
                style: AppTextStyle.title1
                    .of(context, emphasized: true)
                    .copyWith(color: colorScheme.onSurface),
              ),
              if (total != null) ...[
                const SizedBox(width: 6),
                Text(
                  total.unit,
                  style: AppTextStyle.headline
                      .of(context)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
          SizedBox(
            height: desktop ? 132 : 108,
            child: _MemoryGraph(desktop: desktop),
          ),
          if (parts case final parts?) ...[
            const SizedBox(height: 16),
            _memoryBar(parts),
            const SizedBox(height: infoSectionContentGap),
            Text(
              appLocalizations.memoryEstimateDesc,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

const _pendingValue = '—';

String? _size(int? bytes) {
  if (bytes == null) {
    return null;
  }
  final value = bytes.traffic;
  return '${value.value} ${value.unit}';
}

List<Widget> _memoryRows(BuildContext context, _Diagnostics? diagnostics) {
  final connections = diagnostics?.stats.connections;
  final format = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toString(),
  );
  return [
    const SizedBox(height: listSectionGap),
    generateGroup([
      ListItem(
        leading: const GlyphIcon(AppGlyphs.exchanges),
        title: Text(context.appLocalizations.connections),
        trailing: DefaultTextStyle(
          style: DashboardText.figure(context, AppTextStyle.subheadline),
          textAlign: TextAlign.end,
          child: Text(
            connections == null ? _pendingValue : format.format(connections),
          ),
        ),
      ),
    ]),
  ];
}
