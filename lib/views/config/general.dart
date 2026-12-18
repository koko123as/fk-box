import 'package:mew_box/common/common.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/plugins/sfa_settings.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/views/config/on_demand.dart';
import 'package:mew_box/views/config/sfa_service.dart';
import 'package:mew_box/views/config/user_agents.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UaItem extends ConsumerWidget {
  const UaItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final globalUa = ref.watch(
      patchClashConfigProvider.select((state) => state.globalUa),
    );
    return ListItem.open(
      title: Text(appLocalizations.userAgent),
      subtitle: Text(globalUa ?? appLocalizations.defaultText),
      widget: const UserAgentsView(),
    );
  }
}

class DelayTestTimeoutItem extends ConsumerWidget {
  const DelayTestTimeoutItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return ConfigOptionsItem<int>(
      title: (l) => l.delayTestTimeout,
      options: delayTestTimeoutOptions,
      textBuilder: (value) => '$value ms',
      selector: appSettingProvider.select((state) => state.delayTestTimeout),
      onChanged: (ref, value) => ref
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(delayTestTimeout: value)),
    );
  }
}

const _minPort = 1024;
const _maxPort = 49151;

class PortItem extends ConsumerWidget {
  const PortItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final label = appLocalizations.mixedPort;
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    return ListItem.input(
      title: Text(label),
      subtitle: Text('$mixedPort'),
      dialogTitle: label,
      value: '$mixedPort',
      resetValue: '$defaultMixedPort',
      maxLength: TextInputLimits.port,
      keyboardType: TextInputType.number,
      validator: (value) {
        final port = int.tryParse(value?.trim() ?? '');
        if (port == null) {
          return appLocalizations.numberTip(label);
        }
        return port < _minPort || port > _maxPort
            ? appLocalizations.portTip(label)
            : null;
      },
      onChanged: (value) {
        if (value == null) {
          return;
        }
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith(mixedPort: int.parse(value)));
      },
    );
  }
}

class TestUrlItem extends ConsumerWidget {
  const TestUrlItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return ConfigTextItem(
      title: (l) => l.testUrl,
      maxLength: TextInputLimits.url,
      keyboardType: TextInputType.url,
      selector: patchClashConfigProvider.select((state) => state.testUrl),
      normalize: (value) => value.trim(),
      validator: (value, l) =>
          value?.isUrl == true ? null : l.urlTip(l.testUrl),
      onChanged: (ref, value) => ref
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(testUrl: value)),
    );
  }
}

ConfigToggleItem _appSettingToggle({
  required ConfigLabel title,
  required bool Function(AppSettingProps state) select,
  required AppSettingProps Function(AppSettingProps state, bool value) update,
}) {
  return ConfigToggleItem(
    title: title,
    selector: appSettingProvider.select(select),
    onChanged: (ref, value) => ref
        .read(appSettingProvider.notifier)
        .update((state) => update(state, value)),
  );
}

class GeneralView extends ConsumerWidget {
  final SfaSettingsHost? sfaHost;

  const GeneralView({super.key, this.sfaHost});

  List<Widget> _startupItems(AppLocalizations appLocalizations) {
    return [
      if (system.isDesktop || system.isAndroid)
        _appSettingToggle(
          title: (l) => l.autoLaunch,
          select: (state) => state.autoLaunch,
          update: (state, value) => state.copyWith(autoLaunch: value),
        ),
      if (system.isDesktop)
        _appSettingToggle(
          title: (l) => l.silentLaunch,
          select: (state) => state.silentLaunch,
          update: (state, value) => state.copyWith(silentLaunch: value),
        ),
      _appSettingToggle(
        title: (l) => l.autoRun,
        select: (state) => state.autoRun,
        update: (state, value) => state.copyWith(autoRun: value),
      ),
      ListItem.open(
        title: Text(appLocalizations.onDemand),
        widget: const OnDemandView(),
      ),
      _appSettingToggle(
        title: (l) => l.minimizeOnExit,
        select: (state) => state.minimizeOnExit,
        update: (state, value) => state.copyWith(minimizeOnExit: value),
      ),
      if (system.isAndroid) ...[
        _appSettingToggle(
          title: (l) => l.exclude,
          select: (state) => state.hidden,
          update: (state, value) => state.copyWith(hidden: value),
        ),
        _appSettingToggle(
          title: (l) => l.showNotificationStopAction,
          select: (state) => state.showNotificationStopAction,
          update: (state, value) =>
              state.copyWith(showNotificationStopAction: value),
        ),
      ],
    ];
  }

  List<Widget> _connectionItems() {
    return [
      const PortItem(),
      const TestUrlItem(),
      const DelayTestTimeoutItem(),
      _appSettingToggle(
        title: (l) => l.trafficUsage,
        select: (state) => state.trafficStatistics,
        update: (state, value) => state.copyWith(trafficStatistics: value),
      ),
      _appSettingToggle(
        title: (l) => l.autoCloseConnections,
        select: (state) => state.closeConnections,
        update: (state, value) => state.copyWith(closeConnections: value),
      ),
    ];
  }

  List<Widget> _requestItems() {
    return [
      const UaItem(),
      _appSettingToggle(
        title: (l) => l.checkCertificate,
        select: (state) => state.checkCertificate,
        update: (state, value) => state.copyWith(checkCertificate: value),
      ),
    ];
  }

  List<Widget> _logItems() {
    return [
      _appSettingToggle(
        title: (l) => l.logcat,
        select: (state) => state.openLogs,
        update: (state, value) => state.copyWith(openLogs: value),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final serviceHost = sfaHost ?? sfaSettingsHost;
    return BaseScaffold(
      title: appLocalizations.general,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: appLocalizations.startupAndBackground,
            items: _startupItems(appLocalizations),
            footer: appLocalizations.autoRunDesc,
          ),
          generateSection(
            title: appLocalizations.requests,
            items: _requestItems(),
            footer: appLocalizations.checkCertificateDesc,
          ),
          generateSection(
            title: appLocalizations.connection,
            items: _connectionItems(),
          ),
          if (serviceHost != null) SfaServiceSection(host: serviceHost),
          generateSection(
            title: appLocalizations.logsAndDiagnostics,
            items: _logItems(),
            footer: appLocalizations.logcatDesc,
            last: true,
          ),
        ],
      ),
    );
  }
}
