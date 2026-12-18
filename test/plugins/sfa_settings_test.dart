import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/common/constant.dart';
import 'package:mew_box/plugins/sfa_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('$packageName/sfa_settings');
  const host = SfaSettingsHost();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('getAll reads every setting under its native key', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getAll');
      return {
        'allow_bypass': true,
        'dynamic_notification': false,
        'per_app_managed_mode': true,
        'per_app_managed_count': 42,
        'oom_killer_enabled': true,
        'oom_killer_disabled': false,
        'oom_memory_limit_mb': 128,
        'pin_shortcut_supported': true,
        'system_proxy': {'available': true, 'enabled': false},
      };
    });

    final settings = await host.getAll();

    expect(settings.allowBypass, isTrue);
    expect(settings.dynamicNotification, isFalse);
    expect(settings.perAppManagedMode, isTrue);
    expect(settings.perAppManagedCount, 42);
    expect(settings.oomKillerEnabled, isTrue);
    expect(settings.oomKillerDisabled, isFalse);
    expect(settings.oomMemoryLimitMb, 128);
    expect(settings.pinShortcutSupported, isTrue);
    expect(settings.running, isTrue);
    expect(settings.systemProxy, (available: true, enabled: false));
  });

  test('a missing value reads as the SFA default', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => {});

    final settings = await host.getAll();

    expect(settings.dynamicNotification, isTrue);
    expect(settings.oomKillerDisabled, isTrue);
    expect(settings.oomMemoryLimitMb, 50);
    expect(settings.allowBypass, isFalse);
    expect(settings.running, isFalse);
  });

  test('set sends the key and value and answers with the store', () async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return {'oom_memory_limit_mb': 256};
    });

    final settings = await host.set(SfaSettingKey.oomMemoryLimitMb, 256);

    expect(received?.method, 'set');
    expect(received?.arguments, {'key': 'oom_memory_limit_mb', 'value': 256});
    expect(settings.oomMemoryLimitMb, 256);
  });

  test('a refused value surfaces as the native error', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'invalid_setting');
    });

    await expectLater(
      host.set(SfaSettingKey.oomMemoryLimitMb, 1),
      throwsA(isA<PlatformException>()),
    );
  });

  test('requestPinShortcut reports whether the launcher pins', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'requestPinShortcut');
      return false;
    });

    expect(await host.requestPinShortcut(), isFalse);
  });

  test('setSystemProxyEnabled hands the state to the command client', () async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return {
        'system_proxy': {'available': true, 'enabled': true},
      };
    });

    final settings = await host.setSystemProxyEnabled(true);

    expect(received?.method, 'setSystemProxyEnabled');
    expect(received?.arguments, isTrue);
    expect(settings.systemProxy?.enabled, isTrue);
  });
}
