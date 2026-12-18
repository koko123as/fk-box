import 'dart:async';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'advanced_editor.dart';

const _dns = SingBoxAdvancedSection.dns;

/// FlClash's DNS page as sing-box 1.14 takes it: the servers, options and
/// Fake-IP it writes over every profile's own `dns`.
class DnsView extends ConsumerStatefulWidget {
  const DnsView({super.key});

  @override
  ConsumerState<DnsView> createState() => _DnsViewState();
}

class _DnsViewState extends ConsumerState<DnsView>
    with SingBoxAdvancedEditor<DnsView> {
  @override
  SingBoxAdvancedSection get section => _dns;

  Future<void> _putOption(SingBoxDnsOption option, Object? value) async {
    final current = advanced;
    if (current == null) return;
    await save(current.putDnsOption(option, value));
  }

  String? _validateServers(String? value, AppLocalizations appLocalizations) {
    for (final address in splitSingBoxValues(value ?? '')) {
      if (singBoxDnsServerOf(address, tag: '') == null) {
        return appLocalizations.urlTip(address);
      }
    }
    return null;
  }

  String? _validateBootstrap(
    String? value,
    AppLocalizations appLocalizations,
  ) {
    final address = value?.trim() ?? '';
    if (address.isEmpty) return null;
    if (singBoxDnsServerOf(address, tag: '') == null) {
      return appLocalizations.urlTip(address);
    }
    if (singBoxDnsServerIsDomain(address)) {
      return appLocalizations.dnsBootstrapIpTip;
    }
    return null;
  }

  Widget _input(
    BuildContext context, {
    required String title,
    required String value,
    required ValueChanged<String> onChanged,
    FormFieldValidator<String>? validator,
    TextInputType keyboardType = TextInputType.url,
  }) {
    return ListItem.input(
      title: Text(title),
      trailing: valueText(
        context,
        value.isEmpty ? context.appLocalizations.defaultText : value,
      ),
      dialogTitle: title,
      value: value,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: (next) {
        if (next != null && next.trim() != value) onChanged(next.trim());
      },
    );
  }

  Widget _flag(BuildContext context, SingBoxDnsOption option, String title) {
    final appLocalizations = context.appLocalizations;
    final value = advanced?.value(_dns, option.key);
    return ListItem<bool?>.options(
      title: Text(title),
      options: const [null, true, false],
      value: value is bool ? value : null,
      textBuilder: (value) => switch (value) {
        null => appLocalizations.defaultText,
        true => appLocalizations.enabled,
        false => appLocalizations.disabled,
      },
      onChanged: (value) => unawaited(_putOption(option, value)),
    );
  }

  Widget _optionInput(
    BuildContext context,
    SingBoxDnsOption option,
    String title, {
    bool number = false,
  }) {
    final value = advanced?.value(_dns, option.key);
    return _input(
      context,
      title: title,
      value: value == null ? '' : '$value',
      keyboardType: number ? TextInputType.number : TextInputType.url,
      validator: number
          ? (text) => text == null || text.isEmpty || int.tryParse(text) != null
                ? null
                : context.appLocalizations.numberTip(title)
          : null,
      onChanged: (text) =>
          unawaited(_putOption(option, number ? int.tryParse(text) : text)),
    );
  }

  Widget _buildServers(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final current = advanced ?? const SingBoxAdvanced();
    return generateSection(
      title: appLocalizations.dnsNameservers,
      items: [
        _input(
          context,
          title: appLocalizations.dnsNameservers,
          value: current.strings(_dns, 'nameservers').join(', '),
          validator: (value) => _validateServers(value, appLocalizations),
          onChanged: (value) =>
              unawaited(put('nameservers', splitSingBoxValues(value))),
        ),
        _input(
          context,
          title: appLocalizations.dnsBootstrap,
          value: current.text(_dns, 'bootstrap'),
          validator: (value) => _validateBootstrap(value, appLocalizations),
          onChanged: (value) => unawaited(put('bootstrap', value)),
        ),
      ],
      footer: appLocalizations.dnsNameserversDesc,
    );
  }

  Widget _buildOptions(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final strategy = advanced?.value(_dns, SingBoxDnsOption.strategy.key);
    return generateSection(
      title: appLocalizations.options,
      items: [
        ListItem<String?>.options(
          title: Text(appLocalizations.dnsStrategy),
          options: const [null, ...singBoxDnsStrategies],
          value: singBoxDnsStrategies.contains(strategy)
              ? strategy as String
              : null,
          textBuilder: (value) => value ?? appLocalizations.defaultText,
          onChanged: (value) =>
              unawaited(_putOption(SingBoxDnsOption.strategy, value)),
        ),
        _flag(
          context,
          SingBoxDnsOption.disableCache,
          appLocalizations.dnsDisableCache,
        ),
        _flag(
          context,
          SingBoxDnsOption.disableExpire,
          appLocalizations.dnsDisableExpire,
        ),
        _flag(
          context,
          SingBoxDnsOption.optimistic,
          appLocalizations.dnsOptimistic,
        ),
        _flag(
          context,
          SingBoxDnsOption.independentCache,
          appLocalizations.dnsIndependentCache,
        ),
        _flag(
          context,
          SingBoxDnsOption.reverseMapping,
          appLocalizations.dnsReverseMapping,
        ),
        _optionInput(
          context,
          SingBoxDnsOption.cacheCapacity,
          appLocalizations.dnsCacheCapacity,
          number: true,
        ),
        _optionInput(
          context,
          SingBoxDnsOption.timeout,
          appLocalizations.timeout,
        ),
        _optionInput(
          context,
          SingBoxDnsOption.clientSubnet,
          appLocalizations.dnsClientSubnet,
        ),
      ],
      footer: appLocalizations.dnsOptionsDesc,
    );
  }

  Widget _buildFakeIp(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final current = advanced ?? const SingBoxAdvanced();
    return generateSection(
      title: 'Fake-IP',
      items: [
        ListItem.toggle(
          title: const Text('Fake-IP'),
          value: current.value(_dns, 'fakeip') == true,
          onChanged: advanced == null
              ? null
              : (value) => unawaited(put('fakeip', value)),
        ),
        _input(
          context,
          title: appLocalizations.fakeIpInet4Range,
          value: current.text(_dns, 'fakeip_inet4_range'),
          onChanged: (value) => unawaited(put('fakeip_inet4_range', value)),
        ),
        _input(
          context,
          title: appLocalizations.fakeIpInet6Range,
          value: current.text(_dns, 'fakeip_inet6_range'),
          onChanged: (value) => unawaited(put('fakeip_inet6_range', value)),
        ),
        _input(
          context,
          title: appLocalizations.fakeIpFilter,
          value: current.strings(_dns, 'fakeip_filter').join(', '),
          onChanged: (value) =>
              unawaited(put('fakeip_filter', splitSingBoxValues(value))),
        ),
      ],
      footer: appLocalizations.fakeIpDesc,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return Scaffold(
      title: 'DNS',
      isLoading: advanced == null,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          buildSwitch(context),
          _buildServers(context),
          _buildOptions(context),
          _buildFakeIp(context),
          generateSection(
            title: appLocalizations.editAsJson,
            last: true,
            items: [
              buildJsonRow(
                context,
                title: appLocalizations.extendDnsServers,
                key: 'servers',
                addition: SingBoxAddition.dnsServers,
              ),
              buildJsonRow(
                context,
                title: appLocalizations.extendDnsRules,
                key: 'rules',
                addition: SingBoxAddition.dnsRules,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
