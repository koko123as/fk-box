import 'dart:async';

import 'package:mew_box/common/link.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StreamController<Uri> links;
  late List<String> received;
  late List<String?> labels;
  late List<String> files;

  setUp(() {
    links = StreamController<Uri>.broadcast();
    received = [];
    labels = [];
    files = [];
    linkManager.uriLinkStream = () => links.stream;
  });

  tearDown(() async {
    linkManager.destroy();
    await links.close();
  });

  void onLink(ProfileLink link) {
    received.add(link.url);
    labels.add(link.label);
  }

  Future<void> listen() async {
    await linkManager.initAppLinksListen(onLink, onProfileFile: files.add);
  }

  Future<void> emit(String uri) async {
    links.add(Uri.parse(uri));
    await Future<void>.delayed(Duration.zero);
  }

  test('LinkManager is a singleton', () {
    expect(LinkManager(), same(linkManager));
  });

  test('an install-config link reports its url', () async {
    await listen();

    await emit('mewbox://install-config?url=https://example.com/a.yaml');

    expect(received, ['https://example.com/a.yaml']);
  });

  test('an install-config link without a url is ignored', () async {
    await listen();

    await emit('mewbox://install-config');

    expect(received, isEmpty);
  });

  test('an install-config link with a blank url is ignored', () async {
    await listen();

    await emit('mewbox://install-config?url=');
    await emit('mewbox://install-config?url=%20');

    expect(received, isEmpty);
  });

  test(
    'an install-config link with a non-http or control-char url is ignored',
    () async {
      await listen();

      await emit('mewbox://install-config?url=file:///etc/passwd');
      await emit(
        'mewbox://install-config?url=https://example.com/a.yaml%0Aevil',
      );
      await emit(
        'mewbox://install-config?url=${Uri.encodeQueryComponent('ss://abc@1.2.3.4:443\x07#bad')}',
      );
      await emit(
        'mewbox://install-config?url=${Uri.encodeQueryComponent('vless://a@b:443#\u202Ertl')}',
      );

      expect(received, isEmpty);
    },
  );

  test('a link for another host is ignored', () async {
    await listen();

    await emit('mewbox://open-profile?url=https://example.com/a.yaml');

    expect(received, isEmpty);
  });

  test('listening again replaces the previous subscription', () async {
    await listen();
    final first = linkManager.subscription;

    await listen();

    expect(linkManager.subscription, isNot(same(first)));

    await emit('mewbox://install-config?url=https://example.com/a.yaml');

    expect(received, ['https://example.com/a.yaml']);
  });

  test('a link with a scheme the app does not claim is ignored', () async {
    await listen();

    await emit('https://install-config?url=https://example.com/a.yaml');

    expect(received, isEmpty);
  });

  test('an install-config link carries no name of its own', () async {
    await listen();

    await emit('mewbox://install-config?url=https://example.com/a.yaml');

    expect(labels, [null]);
  });

  test('a sing-box import link reports its url and name', () async {
    await listen();

    await emit(
      'sing-box://import-remote-profile'
      '?url=https%3A%2F%2Fexample.com%2Fsub%3Ftoken%3D1#My%20Profile',
    );

    expect(received, ['https://example.com/sub?token=1']);
    expect(labels, ['My Profile']);
  });

  test('a sing-box import link without a name takes the host', () async {
    await listen();

    await emit(
      'sing-box://import-remote-profile?url=https%3A%2F%2Fexample.com%2Fa',
    );

    expect(labels, ['example.com']);
  });

  test('a sing-box link without a usable url is ignored', () async {
    await listen();

    await emit('sing-box://import-remote-profile');
    await emit('sing-box://import-remote-profile?url=file%3A%2F%2F%2Fetc');
    await emit('sing-box://open?url=https%3A%2F%2Fexample.com%2Fa');

    expect(received, isEmpty);
  });

  test('a file link reports its path and nothing else', () async {
    await listen();

    await emit('file:///data/cache/import/profile.bpf');

    expect(files, ['/data/cache/import/profile.bpf']);
    expect(received, isEmpty);
  });

  group('androidLinks', () {
    const channel = MethodChannel('test/link');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<void> push(String link) async {
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall('link', link)),
        (_) {},
      );
    }

    test('delivers the held links, then pushed ones', () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return ['mewbox://install-config?url=https://example.com/a.yaml'];
      });
      final uris = <Uri>[];
      final subscription = androidLinks(channel).listen(uris.add);
      await pumpEventQueue();

      await push('mewbox://install-config?url=https://example.com/b.yaml');
      await pumpEventQueue();

      expect(calls, ['takeLinks']);
      expect(uris.map((uri) => uri.queryParameters['url']), [
        'https://example.com/a.yaml',
        'https://example.com/b.yaml',
      ]);
      await subscription.cancel();
    });
  });

  test('destroy stops delivery and is safe to repeat', () async {
    await listen();

    linkManager.destroy();
    linkManager.destroy();
    await emit('mewbox://install-config?url=https://example.com/a.yaml');

    expect(linkManager.subscription, isNull);
    expect(received, isEmpty);
  });

  group('profileUrlFromQrCodes', () {
    test('accepts a bare url with surrounding whitespace', () {
      expect(
        profileUrlFromQrCodes([' https://example.com/sub?token=1\n']),
        'https://example.com/sub?token=1',
      );
    });

    test('unwraps the url of an install-config link for every scheme', () {
      for (final scheme in ['mewbox']) {
        expect(
          profileUrlFromQrCodes([
            '$scheme://install-config?url=https%3A%2F%2Fexample.com%2Fa.yaml',
          ]),
          'https://example.com/a.yaml',
        );
      }
    });

    test('rejects codes that carry no profile url', () {
      expect(
        profileUrlFromQrCodes([
          null,
          '',
          'plain text',
          'https://',
          'clash://install-config?url=not-a-url',
          'clash://open-profile?url=https://example.com/a.yaml',
          'other://install-config?url=https://example.com/a.yaml',
        ]),
        isNull,
      );
    });

    test('returns the first code that carries a profile url', () {
      expect(
        profileUrlFromQrCodes([
          'plain text',
          'mewbox://install-config?url=https://example.com/first.yaml',
          'https://example.com/second.yaml',
        ]),
        'https://example.com/first.yaml',
      );
    });
  });
}
