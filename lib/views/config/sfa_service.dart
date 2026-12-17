import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/plugins/sfa_settings.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/ui.dart';

/// B-box's `ServiceSettingsPage` and the memory rows of its
/// `CoreSettingsPage`: the options Android's VPN service reads itself.
class SfaServiceSection extends StatefulWidget {
  final SfaSettingsHost? host;

  const SfaServiceSection({super.key, this.host});

  @override
  State<SfaServiceSection> createState() => _SfaServiceSectionState();
}

class _SfaServiceSectionState extends State<SfaServiceSection> {
  SfaSettings? _settings;
  bool _changing = false;

  SfaSettingsHost? get _host => widget.host ?? sfaSettingsHost;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final host = _host;
    if (host == null) return;
    final settings = await globalState.safeRun(host.getAll);
    if (mounted && settings != null) setState(() => _settings = settings);
  }

  /// B-box's `setSetting`: every row waits while one change is applied, and
  /// a change a running VPN takes only at its next start says so.
  Future<void> _change(
    Future<SfaSettings> Function(SfaSettingsHost host) apply, {
    bool restartRequired = false,
  }) async {
    final host = _host;
    if (host == null || _changing) return;
    setState(() => _changing = true);
    final settings = await globalState.safeRun(() => apply(host));
    if (!mounted) return;
    setState(() {
      _changing = false;
      if (settings != null) _settings = settings;
    });
    if (settings != null && restartRequired && settings.running) {
      dialogs.showBanner(context.appLocalizations.restartVpnToApply);
    }
  }

  void _set(String key, Object value) {
    final ask = !SfaSettingKey.autoRestart.contains(key);
    unawaited(_change((host) => host.set(key, value), restartRequired: ask));
  }

  void _setSystemProxy(bool enabled) {
    unawaited(_change((host) => host.setSystemProxyEnabled(enabled)));
  }

  Future<void> _pinShortcut() async {
    final host = _host;
    if (host == null) return;
    final pinned = await globalState.safeRun(host.requestPinShortcut);
    if (!mounted) return;
    if (pinned == false) {
      dialogs.showBanner(
        context.appLocalizations.shortcutUnsupported,
        level: BannerLevel.error,
      );
    }
  }

  Widget _toggle({
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListItem.toggle(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      value: value,
      onChanged: _changing ? null : onChanged,
    );
  }

  String? _validateLimit(String? value, String label) {
    final limit = int.tryParse(value?.trim() ?? '');
    final l = context.appLocalizations;
    if (limit == null) return l.numberTip(label);
    if (limit < sfaOomMemoryLimitMin) return l.memoryLimitRangeTip;
    if (limit > sfaOomMemoryLimitMax) return l.memoryLimitRangeTip;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) return const SizedBox.shrink();
    final l = context.appLocalizations;
    final systemProxy = settings.systemProxy;
    return Column(
      children: [
        generateSection(
          title: l.vpnService,
          items: [
            _toggle(
              title: l.allowBypass,
              subtitle: l.allowBypassDesc,
              value: settings.allowBypass,
              onChanged: (value) => _set(SfaSettingKey.allowBypass, value),
            ),
            if (systemProxy != null && systemProxy.available)
              _toggle(
                title: l.vpnHttpProxy,
                subtitle: l.vpnHttpProxyDesc,
                value: systemProxy.enabled,
                onChanged: _setSystemProxy,
              ),
            _toggle(
              title: l.dynamicNotification,
              subtitle: l.dynamicNotificationDesc,
              value: settings.dynamicNotification,
              onChanged: (value) =>
                  _set(SfaSettingKey.dynamicNotification, value),
            ),
            _toggle(
              title: l.managedPerAppProxy,
              subtitle: settings.perAppManagedMode
                  ? l.managedPerAppProxyCount(settings.perAppManagedCount)
                  : l.managedPerAppProxyDesc,
              value: settings.perAppManagedMode,
              onChanged: (value) =>
                  _set(SfaSettingKey.perAppManagedMode, value),
            ),
            if (settings.pinShortcutSupported)
              ListItem(
                title: Text(l.addToggleShortcut),
                subtitle: Text(l.addToggleShortcutDesc),
                onTap: () => unawaited(_pinShortcut()),
              ),
          ],
        ),
        generateSection(
          title: l.memoryProtection,
          items: [
            _toggle(
              title: l.oomKillerEnabled,
              value: settings.oomKillerEnabled,
              onChanged: (value) =>
                  _set(SfaSettingKey.oomKillerEnabled, value),
            ),
            _toggle(
              title: l.oomKillerDisabled,
              value: settings.oomKillerDisabled,
              onChanged: (value) =>
                  _set(SfaSettingKey.oomKillerDisabled, value),
            ),
            ListItem.input(
              title: Text(l.memoryLimit),
              subtitle: Text('${settings.oomMemoryLimitMb} MiB'),
              dialogTitle: l.memoryLimit,
              value: '${settings.oomMemoryLimitMb}',
              suffixText: 'MiB',
              resetValue: '$sfaOomMemoryLimitDefault',
              maxLength: 4,
              keyboardType: TextInputType.number,
              validator: (value) => _validateLimit(value, l.memoryLimit),
              onChanged: (value) {
                final limit = int.tryParse(value?.trim() ?? '');
                if (limit == null) return;
                _set(SfaSettingKey.oomMemoryLimitMb, limit);
              },
            ),
          ],
        ),
      ],
    );
  }
}
