import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';

import 'core_api.dart';
import 'dto.dart';
import 'mapping.dart';

/// [CoreApi] answers in wire types; these read them as the app's models.
extension ModelApi on CoreApi {
  Future<CoreCapabilities> getCapabilities() async =>
      capabilitiesOf(await capabilities());

  Future<CoreMemoryStats> getMemoryStats({StatsView? view}) async =>
      memoryOf(await stats(view: view));

  Future<List<ExternalProvider>> getExternalProviders() async => [
    for (final info in await providers()) providerOf(info),
  ];

  Future<ExternalProvider?> getExternalProvider(String name) async {
    final info = await provider(name);
    return info == null ? null : providerOf(info);
  }

  Future<RuleSetInfo> inspectRules(String name, {String? url}) async {
    final info = await inspectRuleSet(name, url: url);
    return (
      behavior: RuleProviderBehavior.values.byName(info.behavior),
      format: RuleProviderFormat.values.byName(info.format),
    );
  }

  Future<String> dumpRules(String profilePath) async =>
      (await dumpRuleSet(profilePath)).text ?? '';

  Future<RuleTable> getRules() async => RuleTable.fromJson(await ruleList());

  Future<OutboundIpResult> probeOutboundIp(
    OutboundIpParams params, {
    Duration? guard,
  }) async => outboundIpResultOf(
    await outboundIp(
      params.proxyName,
      params.urls,
      timeout: params.timeout,
      guard: guard,
    ),
  );

  Future<List<ServiceCheckItem>> probeServices(
    ServiceCheckParams params, {
    Duration? guard,
  }) async => [
    for (final item in await checkServices(
      params.proxyName,
      params.names,
      timeout: params.timeout,
      guard: guard,
    ))
      serviceCheckItemOf(item),
  ];
}
