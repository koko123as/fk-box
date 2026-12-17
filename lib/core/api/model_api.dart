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
