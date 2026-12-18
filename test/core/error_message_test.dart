import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:mew_box/common/app_localizations.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/webdav.dart';
import 'package:mew_box/core/desktop/helper_client.dart';
import 'package:mew_box/core/desktop/launch_policy.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppLocalizations appLocalizations;

  setUpAll(() async {
    appLocalizations = loadAppLocalizations(const Locale('en'));
  });

  DioException dioError(
    DioExceptionType type, {
    int? statusCode,
    Object? cause,
  }) {
    final options = RequestOptions(path: '/');
    return DioException(
      requestOptions: options,
      type: type,
      error: cause,
      response: statusCode == null
          ? null
          : Response<void>(requestOptions: options, statusCode: statusCode),
    );
  }

  group('Dio failures name their cause', () {
    final cases = <String, (DioException, String Function(AppLocalizations))>{
      'timeout': (
        dioError(DioExceptionType.receiveTimeout),
        (l) => l.networkTimeoutError,
      ),
      'host lookup': (
        dioError(
          DioExceptionType.connectionError,
          cause: const SocketException("Failed host lookup: 'sub.example'"),
        ),
        (l) => l.networkHostLookupError,
      ),
      'refused connection': (
        dioError(
          DioExceptionType.connectionError,
          cause: const SocketException('Connection refused'),
        ),
        (l) => l.networkConnectionError,
      ),
      'TLS handshake': (
        dioError(
          DioExceptionType.unknown,
          cause: const HandshakeException('CERTIFICATE_VERIFY_FAILED'),
        ),
        (l) => l.networkTlsError,
      ),
      'bad certificate': (
        dioError(DioExceptionType.badCertificate),
        (l) => l.networkTlsError,
      ),
      'HTTP 403': (
        dioError(DioExceptionType.badResponse, statusCode: 403),
        (l) => l.networkAccessDeniedError(403),
      ),
      'HTTP 404': (
        dioError(DioExceptionType.badResponse, statusCode: 404),
        (l) => l.networkNotFoundError(404),
      ),
      'HTTP 429': (
        dioError(DioExceptionType.badResponse, statusCode: 429),
        (l) => l.networkRateLimitedError,
      ),
      'HTTP 502': (
        dioError(DioExceptionType.badResponse, statusCode: 502),
        (l) => l.networkServerError(502),
      ),
      'HTTP 400': (
        dioError(DioExceptionType.badResponse, statusCode: 400),
        (l) => l.networkBadResponseError(400),
      ),
    };
    for (final MapEntry(key: name, value: (error, expected)) in cases.entries) {
      test(name, () {
        expect(
          networkErrorMessage(error, appLocalizations),
          expected(appLocalizations),
        );
      });
    }
  });

  test('keeps the detail of an unclassified Dio failure', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/'),
      error: const FormatException('bad body'),
      message: 'bad body',
    );
    expect(
      networkErrorMessage(error, appLocalizations),
      appLocalizations.networkRequestFailed('bad body'),
    );
  });

  test('leaves bare socket and timeout errors to the caller', () {
    expect(
      networkErrorMessage(const SocketException('refused'), appLocalizations),
      isNull,
    );
    expect(
      networkErrorMessage(TimeoutException('core'), appLocalizations),
      isNull,
    );
    expect(networkErrorMessage(StateError('boom'), appLocalizations), isNull);
  });

  test('maps WebDAV status failures like any HTTP response', () {
    expect(
      networkErrorMessage(
        const DAVException(method: 'PUT', path: '/a', statusCode: 401),
        appLocalizations,
      ),
      appLocalizations.networkAccessDeniedError(401),
    );
  });

  test('maps Core request failures by their reason and status', () {
    expect(
      networkErrorMessage(
        const CoreMethodException(
          code: 'request_bad_response',
          message: '403 Forbidden',
          details: {'providerName': 'sub', 'statusCode': 403},
        ),
        appLocalizations,
      ),
      appLocalizations.networkAccessDeniedError(403),
    );
    expect(
      networkErrorMessage(
        const CoreMethodException(
          code: 'request_bad_response',
          message: '503 Service Unavailable',
        ),
        appLocalizations,
      ),
      appLocalizations.networkServerError(503),
    );
    expect(
      networkErrorMessage(
        const CoreMethodException(
          code: 'request_error',
          message: 'context deadline exceeded',
          details: {'reason': 'timeout'},
        ),
        appLocalizations,
      ),
      appLocalizations.networkTimeoutError,
    );
    expect(
      networkErrorMessage(
        const CoreMethodException(code: 'request_error', message: 'odd'),
        appLocalizations,
      ),
      appLocalizations.networkRequestFailed('odd'),
    );
  });

  test('uses the Core message for non-request failures', () {
    expect(
      userFacingErrorMessage(
        const CoreMethodException(
          code: 'provider_update_error',
          message: 'proxy 0: unsupported type',
        ),
        appLocalizations,
      ),
      'proxy 0: unsupported type',
    );
  });

  test('says the Core is not running when it cannot be reached', () {
    for (final code in const [
      'core_unavailable',
      'transport_disconnected',
      'transport_error',
    ]) {
      expect(
        userFacingErrorMessage(
          CoreMethodException(code: code, message: 'Core is not connected'),
          appLocalizations,
        ),
        'The core is not running. Try again once it has started.',
        reason: code,
      );
    }
    expect(
      userFacingErrorMessage(
        const CoreMethodException(code: 'core_unavailable', message: ''),
        lookupAppLocalizations(const Locale('zh')),
      ),
      '核心未运行，请在核心启动后重试',
    );
  });

  test('says in the app language what sing-box cannot do', () {
    const unsupported = CoreMethodException(
      code: 'unsupported',
      message: 'not offered',
    );
    const noMode = CoreMethodException(
      code: 'invalid_params',
      message: 'no clash_mode global',
      details: {'clashMode': 'global'},
    );
    for (final locale in const [Locale('en'), Locale('zh'), Locale('ja')]) {
      final l10n = lookupAppLocalizations(locale);
      expect(
        userFacingErrorMessage(unsupported, l10n),
        l10n.coreUnsupportedTip,
      );
      expect(userFacingErrorMessage(noMode, l10n), l10n.modeUnavailableTip);
    }
    expect(
      userFacingErrorMessage(
        noMode,
        lookupAppLocalizations(const Locale('zh')),
      ),
      '当前配置没有该模式的规则',
    );
  });

  group('a profile that cannot run', () {
    String message(ProfileConfigError kind, [String? detail]) =>
        userFacingErrorMessage(
          ProfileConfigException(kind, detail),
          appLocalizations,
        );

    test('names each kind in the app language', () {
      expect(
        message(ProfileConfigError.empty),
        appLocalizations.emptyTip(appLocalizations.profile),
      );
      expect(
        message(ProfileConfigError.notJson, 'Unexpected end'),
        appLocalizations.profileNotJsonTip('Unexpected end'),
      );
      expect(
        message(ProfileConfigError.clash),
        appLocalizations.clashProfileUnsupportedTip,
      );
      expect(
        message(ProfileConfigError.checkFailed, 'unknown field'),
        appLocalizations.configCheckFailedTip('unknown field'),
      );
      expect(
        message(ProfileConfigError.checkFailed),
        appLocalizations.configCheckFailed,
      );
      expect(
        message(ProfileConfigError.scriptMissing),
        appLocalizations.scriptMissingTip,
      );
      expect(
        userFacingErrorMessage(
          const ProfileConfigException(ProfileConfigError.scriptMissing),
          lookupAppLocalizations(const Locale('zh')),
        ),
        '配置选用的脚本不存在，请重新选择',
      );
    });

    test('carries no Chinese in English', () {
      final cjk = RegExp(r'[\u4e00-\u9fff]');
      for (final kind in ProfileConfigError.values) {
        expect(message(kind, 'detail'), isNot(contains(cjk)), reason: '$kind');
        expect(message(kind, 'detail'), isNot(contains('ProfileConfig')));
      }
    });
  });

  group('a Core start that fails', () {
    test('calls a Core that never answers unavailable', () {
      final silent = TimeoutException('Core method core.hello timed out');

      expect(
        userFacingErrorMessage(silent, appLocalizations),
        appLocalizations.coreUnavailableTip,
      );
    });
  });

  group('an elevated config the policy refuses', () {
    test('words what the Helper refused', () {
      expect(
        userFacingErrorMessage(
          const HelperException(
            code: 'insecureFeature',
            message: 'Tor outbound',
          ),
          appLocalizations,
        ),
        appLocalizations.elevatedInsecureFeatureTip('Tor outbound'),
      );
      expect(
        userFacingErrorMessage(
          const HelperException(code: 'externalPath', message: '/etc/x'),
          appLocalizations,
        ),
        appLocalizations.elevatedExternalPathTip('/etc/x'),
      );
    });

    test('words what the app refused for a setuid sing-box', () {
      expect(
        userFacingErrorMessage(
          const SingBoxException(SingBoxError.externalPath, '/etc/x'),
          appLocalizations,
        ),
        contains('/etc/x'),
      );
      expect(
        userFacingErrorMessage(
          const SingBoxException(
            SingBoxError.insecureFeature,
            'NTP `write_to_system`',
          ),
          appLocalizations,
        ),
        appLocalizations.elevatedInsecureFeatureTip('NTP `write_to_system`'),
      );
    });
  });

  group('a lost Core session', () {
    test('says the connection is gone when it has no cause', () {
      expect(
        coreSessionLostMessage(null, appLocalizations),
        'The app lost its connection to the core',
      );
      expect(
        coreSessionLostMessage(
          null,
          lookupAppLocalizations(const Locale('zh')),
        ),
        '应用与核心的连接已断开',
      );
    });

    test('adds the cause in the words used for any error', () {
      expect(
        coreSessionLostMessage(
          const CoreMethodException(code: 'io', message: 'pipe reset'),
          appLocalizations,
        ),
        'The app lost its connection to the core: pipe reset',
      );
    });
  });

  group('policy-blocked Core launch', () {
    const blocked = HelperException(
      code: 'processLaunchFailed',
      message: 'spawn failed',
      details: {'osError': 577},
    );

    tearDown(() {
      smartAppControlStateReader = readSmartAppControlState;
    });

    test('names Smart App Control when it is on', () {
      smartAppControlStateReader = () => SmartAppControlState.on;

      expect(
        userFacingErrorMessage(blocked, appLocalizations),
        appLocalizations.coreBlockedBySmartAppControlTip,
      );
    });

    test('names the generic policy with its error code otherwise', () {
      smartAppControlStateReader = () => SmartAppControlState.off;

      expect(
        userFacingErrorMessage(blocked, appLocalizations),
        appLocalizations.coreBlockedByPolicyTip(577),
      );
    });

    test('leaves other start failures on the raw description', () {
      smartAppControlStateReader = () => SmartAppControlState.on;
      const timedOut = HelperException(
        code: 'transportError',
        message: 'Helper start request failed',
      );

      expect(
        userFacingErrorMessage(timedOut, appLocalizations),
        timedOut.toString(),
      );
    });
  });

  test('a sing-box failure reads in the user\'s language', () {
    expect(
      userFacingErrorMessage(
        const SingBoxException(SingBoxError.wrongVersion, null, '1.14.9'),
        appLocalizations,
      ),
      'sing-box Unknown was installed, but 1.14.9 was expected',
    );
    expect(
      userFacingErrorMessage(
        const SingBoxException(SingBoxError.downloadFailed, 'refused'),
        appLocalizations,
      ),
      'Couldn’t download sing-box: refused',
    );
    expect(
      userFacingErrorMessage(
        const SingBoxException(SingBoxError.stopFailed),
        appLocalizations,
      ),
      appLocalizations.singBoxStopFailedTip,
    );
  });
}
