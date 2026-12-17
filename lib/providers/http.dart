import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/providers/config.dart';
import 'package:mew_box/providers/core_features.dart';
import 'package:mew_box/providers/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MewBoxHttpOverrides extends HttpOverrides {
  final ProviderContainer _container;

  MewBoxHttpOverrides(this._container);

  static String findProxyFor(ProviderContainer container, Uri url) {
    final read = container.read;
    if ([localhost].contains(url.host)) {
      return 'DIRECT';
    }
    final isStart = read(isStartProvider);
    final suspend = read(servicePausedProvider);
    if (!isStart || suspend) return 'DIRECT';
    final mixedPort = read(mixedPortProvider);
    final credential = read(hostCredentialProvider);
    final userInfo = credential.isNotEmpty ? '$credential@' : '';
    return 'PROXY ${userInfo}localhost:$mixedPort';
  }

  static bool allowBadCertificate(
    ProviderContainer container,
    X509Certificate certificate,
    String host,
    int port,
  ) {
    final checkCertificate = container.read(
      appSettingProvider.select((state) => state.checkCertificate),
    );
    commonPrint.log(
      'untrusted certificate for $host:$port issued by ${certificate.issuer}, '
      'check: $checkCertificate',
      logLevel: LogLevel.warning,
    );
    return !checkCertificate;
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (certificate, host, port) =>
        allowBadCertificate(_container, certificate, host, port);
    client.findProxy = (url) => findProxyFor(_container, url);
    return client;
  }
}
