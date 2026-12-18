import 'package:flutter/services.dart';
import 'package:mew_box/common/exception.dart';
import 'package:mew_box/core/singbox/android_bridge.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(singBoxChannelName);
  final calls = <MethodCall>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'checkConfig':
          return call.arguments == '{}' ? null : 'decode config: bad';
        case 'reload':
          throw PlatformException(code: 'not_running', message: 'not_running');
        case 'stop':
          return null;
      }
      return {'available': true, 'selected': true, 'running': true};
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('checkConfig returns null or the error message', () async {
    const bridge = SingBoxAndroidBridge();

    expect(await bridge.checkConfig('{}'), isNull);
    expect(await bridge.checkConfig('{"x"}'), 'decode config: bad');
  });

  test('start and status decode the native status', () async {
    const bridge = SingBoxAndroidBridge();

    final started = await bridge.start('{}');
    final status = await bridge.status();

    expect(started.running, isTrue);
    expect(status.available && status.selected, isTrue);
    expect(calls.map((call) => call.method), ['start', 'status']);
    expect(calls.first.arguments, '{}');
  });

  test('stop with no result reads as not running', () async {
    final status = await const SingBoxAndroidBridge().stop();

    expect(status.available || status.selected || status.running, isFalse);
  });

  test(
    'a failure the host names by code reads in the user\'s language',
    () async {
      await expectLater(
        const SingBoxAndroidBridge().reload('{}'),
        throwsA(
          isA<MessageException>().having(
            (error) => error.message,
            'message',
            'Core is not running',
          ),
        ),
      );
    },
  );

  test('sing-box log lines reach the app log by their level', () {
    expect(
      singBoxLogLines([
        {'level': 2, 'message': 'initial rule-set: geosite-cn: timeout'},
        {'level': 3, 'message': 'inbound/tun[tun-in]: slow'},
        {'level': 'x'},
      ]),
      [
        (LogLevel.error, 'sing-box: initial rule-set: geosite-cn: timeout'),
        (LogLevel.warning, 'sing-box: inbound/tun[tun-in]: slow'),
      ],
    );
    expect(singBoxLogLines(null), isEmpty);
  });

  test('a sing-box failure keeps sing-box\'s own message', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(
        code: 'singbox',
        message: 'decode config: bad',
      ),
    );

    await expectLater(
      const SingBoxAndroidBridge().stop(),
      throwsA(
        isA<MessageException>().having(
          (error) => error.message,
          'message',
          'decode config: bad',
        ),
      ),
    );
  });
}
