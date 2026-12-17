import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/core/api/dto.dart';

/// What one probe request got back.
final class ProbeResponse {
  final int status;
  final String body;

  /// Milliseconds until the response headers arrived.
  final int delay;

  const ProbeResponse(this.status, this.body, {this.delay = 0});
}

/// A GET of [url] through the mixed inbound on [proxyPort], or out of the
/// device's own route when it is null. [whileOpen] runs once the headers are
/// in and before the connection closes, so sing-box still lists it.
typedef ProbeFetch =
    Future<ProbeResponse> Function(
      Uri url, {
      int? proxyPort,
      required Duration timeout,
      Future<void> Function()? whileOpen,
    });

const _bodyLimit = 64 * 1024;
const _userAgent = 'MewBox';

Future<ProbeResponse> fetchProbe(
  Uri url, {
  int? proxyPort,
  required Duration timeout,
  Future<void> Function()? whileOpen,
}) async {
  final client = HttpClient()
    ..connectionTimeout = timeout
    ..userAgent = _userAgent
    ..findProxy = (_) =>
        proxyPort == null ? 'DIRECT' : 'PROXY 127.0.0.1:$proxyPort';
  try {
    return await _get(client, url, whileOpen).timeout(timeout);
  } finally {
    client.close(force: true);
  }
}

Future<ProbeResponse> _get(
  HttpClient client,
  Uri url,
  Future<void> Function()? whileOpen,
) async {
  final watch = Stopwatch()..start();
  final request = await client.getUrl(url);
  request.followRedirects = false;
  request.headers.set(HttpHeaders.acceptHeader, 'application/json, */*');
  final response = await request.close();
  final delay = watch.elapsedMilliseconds;
  final bytes = <int>[];
  await for (final chunk in response) {
    bytes.addAll(chunk);
    if (bytes.length >= _bodyLimit) break;
  }
  if (whileOpen != null) await whileOpen();
  final body = utf8.decode(
    bytes.length > _bodyLimit ? bytes.sublist(0, _bodyLimit) : bytes,
    allowMalformed: true,
  );
  return ProbeResponse(response.statusCode, body, delay: delay);
}

/// Where each service is checked, by the ids `ServiceTarget` names. A
/// `cdn-cgi/trace` page also tells the region the service sees.
const serviceProbeUrls = {
  'google': 'https://www.google.com/generate_204',
  'github': 'https://github.com/robots.txt',
  'youtube': 'https://www.youtube.com/generate_204',
  'chatgpt': 'https://chatgpt.com/cdn-cgi/trace',
  'claude': 'https://claude.ai/cdn-cgi/trace',
  'gemini': 'https://gemini.google.com/robots.txt',
  'netflix': 'https://www.netflix.com/robots.txt',
  'disney-plus': 'https://www.disneyplus.com/robots.txt',
  'prime-video': 'https://www.primevideo.com/robots.txt',
  'spotify': 'https://www.spotify.com/robots.txt',
  'tiktok': 'https://www.tiktok.com/robots.txt',
  'discord': 'https://discord.com/cdn-cgi/trace',
  'bilibili': 'https://www.bilibili.com/robots.txt',
  'telegram': 'https://telegram.org/robots.txt',
  'cloudflare': 'https://www.cloudflare.com/cdn-cgi/trace',
};

/// Regions OpenAI does not serve, read off the ChatGPT trace page.
const _openAiBlockedRegions = {'CN', 'HK', 'MO', 'RU', 'IR', 'KP', 'SY', 'CU'};

/// The `key=value` lines of a Cloudflare trace page.
Map<String, String> traceFieldsOf(String body) => {
  for (final line in const LineSplitter().convert(body))
    if (line.indexOf('=') case final at when at > 0)
      line.substring(0, at).trim(): line.substring(at + 1).trim(),
};

typedef ServiceVerdict = ({String status, String region, String ip});

/// What an HTTP answer says about a service: any answer is reachable except a
/// refusal (403, 451) or a server error.
ServiceVerdict serviceVerdictOf(String name, ProbeResponse response) {
  final trace = traceFieldsOf(response.body);
  final region = (trace['loc'] ?? '').toUpperCase();
  final ip = trace['ip'] ?? '';
  final status = switch (response.status) {
    403 || 451 => 'blocked',
    >= 500 => 'unavailable',
    _ when name == 'chatgpt' && _openAiBlockedRegions.contains(region) =>
      'unsupported-region',
    _ => 'available',
  };
  return (status: status, region: region, ip: ip);
}

/// The status for a request that got no HTTP answer.
String serviceFailureOf(Object error) => switch (error) {
  TimeoutException() => 'timeout',
  SocketException(:final message) when message.contains('timed out') =>
    'timeout',
  _ => 'failed',
};

/// The outbound chain sing-box took to [host], newest connection first.
typedef ProbeChains = Future<List<String>> Function(String host);

/// Where a probe run sends its requests and what it stamps on its answers.
final class ProbeRoute {
  final ProbeFetch fetch;
  final int? proxyPort;
  final RouteStampDto stamp;
  final ProbeChains? chainsOf;

  const ProbeRoute({
    required this.fetch,
    required this.proxyPort,
    required this.stamp,
    this.chainsOf,
  });

  Future<(ProbeResponse, List<String>)> get(
    String url,
    Duration timeout,
  ) async {
    final uri = Uri.parse(url);
    var chains = const <String>[];
    final response = await fetch(
      uri,
      proxyPort: proxyPort,
      timeout: timeout,
      whileOpen: chainsOf == null
          ? null
          : () async => chains = await chainsOf!(uri.host),
    );
    return (response, chains);
  }
}

bool _anyBody(String url, String body) => body.trim().isNotEmpty;

/// Asks [urls] in order, each with what is left of [timeout] (at most half of
/// it while another source remains), and answers with the first 200 whose body
/// [accept] reads. With none, the error says whether they all timed out.
Future<OutboundIp> probeOutboundIp(
  ProbeRoute route,
  List<String> urls, {
  required Duration timeout,
  bool Function(String url, String body) accept = _anyBody,
}) async {
  final deadline = DateTime.now().add(timeout);
  var timedOut = true;
  for (final (index, url) in urls.indexed) {
    final left = deadline.difference(DateTime.now());
    if (left <= Duration.zero) break;
    final slice = index < urls.length - 1 && left > timeout ~/ 2
        ? timeout ~/ 2
        : left;
    try {
      final (response, chains) = await route.get(url, slice);
      timedOut = false;
      if (response.status == 200 && accept(url, response.body)) {
        return OutboundIp(
          url: url,
          body: response.body,
          delay: response.delay,
          chains: chains,
          stamp: route.stamp,
        );
      }
    } on Exception catch (error) {
      if (serviceFailureOf(error) != 'timeout') timedOut = false;
    }
  }
  return OutboundIp(
    url: '',
    body: '',
    delay: 0,
    chains: const [],
    error: timedOut ? 'timeout' : 'failed',
    stamp: route.stamp,
  );
}

/// Checks each of [names] at once; an empty list checks every service in
/// [serviceProbeUrls] and an unknown name answers failed.
Future<List<ServiceItem>> probeServices(
  ProbeRoute route,
  List<String> names, {
  required Duration timeout,
}) {
  final targets = names.isEmpty ? serviceProbeUrls.keys.toList() : names;
  return Future.wait([
    for (final name in targets) _probeService(route, name, timeout),
  ]);
}

Future<ServiceItem> _probeService(
  ProbeRoute route,
  String name,
  Duration timeout,
) async {
  final url = serviceProbeUrls[name];
  ServiceItem failed(String status) => ServiceItem(
        name: name,
        status: status,
        region: '',
        ip: '',
        delay: 0,
        chains: const [],
        checkedAt: DateTime.now().millisecondsSinceEpoch,
        stamp: route.stamp,
      );
  if (url == null) return failed('failed');
  try {
    final (response, chains) = await route.get(url, timeout);
    final verdict = serviceVerdictOf(name, response);
    return ServiceItem(
      name: name,
      status: verdict.status,
      region: verdict.region,
      ip: verdict.ip,
      delay: response.delay,
      chains: chains,
      checkedAt: DateTime.now().millisecondsSinceEpoch,
      stamp: route.stamp,
    );
  } on Exception catch (error) {
    return failed(serviceFailureOf(error));
  }
}

/// What sing-box lists for the selectors and groups: which member each picks.
String routeKeyOf(Map<String, JsonMap> proxies) => [
  for (final MapEntry(key: name, value: proxy) in proxies.entries)
    if (proxy['now'] case final String now) '$name=$now',
].join('\u0000');

/// The chain of the newest connection to [host]; empty when sing-box lists
/// none or does not answer in time.
Future<List<String>> connectionChainsTo(
  Future<JsonMap> Function() connections,
  String host,
) async {
  try {
    final listing = await connections().timeout(
      const Duration(seconds: 2),
    );
    final items = listing['connections'];
    if (items is! List) return const [];
    for (final item in items.reversed) {
      if (item case {
        'metadata': {'host': final String to},
        'chains': final List chains,
      } when to == host) {
        return chains.whereType<String>().toList();
      }
    }
  } on Exception {
    return const [];
  }
  return const [];
}
