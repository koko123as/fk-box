import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:rust_api/link.dart';

import 'constant.dart';
import 'protocol.dart';
import 'string.dart';

String? profileUrlFromQrCodes(Iterable<String?> values) {
  for (final value in values) {
    final text = value?.trim();
    if (text == null || text.isEmpty) {
      continue;
    }
    if (text.isUrl) {
      return text;
    }
    final uri = Uri.tryParse(text);
    if (uri == null || !protocolSchemes.contains(uri.scheme)) {
      continue;
    }
    final url = _installConfigUrl(uri);
    if (url != null) {
      return url;
    }
  }
  return null;
}

final _linkControlChars = RegExp(r'[\x00-\x1F\x7F\u202A-\u202E\u2066-\u2069]');

String? _installConfigUrl(Uri uri) {
  if (uri.host != 'install-config') {
    return null;
  }
  return _profileUrl(uri.queryParameters['url']);
}

String? _profileUrl(String? value) {
  final url = value?.trim();
  if (url == null ||
      url.isEmpty ||
      _linkControlChars.hasMatch(url) ||
      !url.isUrl) {
    return null;
  }
  return url;
}

/// A link that asks to add a profile: its url, and the name the link gives it.
typedef ProfileLink = ({String url, String? label});

/// SFA's `sing-box://import-remote-profile?url=<url>#<name>`, read the way
/// libbox's `ParseRemoteProfileImportLink` reads it: a link without a name is
/// named for the host it downloads from.
@visibleForTesting
ProfileLink? singBoxImportLink(Uri uri) {
  if (uri.scheme != singBoxImportScheme || uri.host != singBoxImportHost) {
    return null;
  }
  final url = _profileUrl(uri.queryParameters['url']);
  if (url == null) {
    return null;
  }
  final name = _decodedFragment(uri).trim();
  final label = name.isNotEmpty && !_linkControlChars.hasMatch(name)
      ? name
      : Uri.tryParse(url)?.host;
  return (url: url, label: label);
}

String _decodedFragment(Uri uri) {
  try {
    return Uri.decodeComponent(uri.fragment);
  } on ArgumentError {
    return uri.fragment;
  }
}

const singBoxImportScheme = 'sing-box';

const singBoxImportHost = 'import-remote-profile';

const _linkChannel = MethodChannel('$packageName/link');

/// The links Android hands MainActivity. The plugin holds those that come
/// before `takeLinks` and pushes the rest, holding again any nobody takes.
@visibleForTesting
Stream<Uri> androidLinks([MethodChannel channel = _linkChannel]) {
  late final StreamController<Uri> controller;
  void add(Object? link) {
    final uri = link is String ? Uri.tryParse(link) : null;
    if (uri != null) {
      controller.add(uri);
    }
  }

  controller = StreamController<Uri>(
    onListen: () async {
      channel.setMethodCallHandler((call) async {
        if (call.method != 'link') {
          throw MissingPluginException();
        }
        add(call.arguments);
      });
      final pending = await channel.invokeListMethod<String>('takeLinks');
      pending?.forEach(add);
    },
    onCancel: () {
      channel.setMethodCallHandler(null);
      return controller.close();
    },
  );
  return controller.stream;
}

class LinkManager {
  static LinkManager? _instance;
  StreamSubscription? subscription;

  LinkManager._internal();

  @visibleForTesting
  Stream<Uri> Function() uriLinkStream = () =>
      Platform.isAndroid ? androidLinks() : desktopLinks();

  /// [onProfileFile] gets the path of a file another app opened with
  /// MewBox, which Android's `LinkPlugin` copied where Dart can read it.
  Future<void> initAppLinksListen(
    void Function(ProfileLink link) onProfileLink, {
    void Function(String path)? onProfileFile,
  }) async {
    destroy();
    subscription = uriLinkStream().listen((uri) {
      _handle(uri, onProfileLink, onProfileFile);
    });
  }

  void _handle(
    Uri uri,
    void Function(ProfileLink link) onProfileLink,
    void Function(String path)? onProfileFile,
  ) {
    if (uri.scheme == 'file') {
      if (uri.path.isNotEmpty) onProfileFile?.call(uri.toFilePath());
      return;
    }
    final singBox = singBoxImportLink(uri);
    if (singBox != null) {
      onProfileLink(singBox);
      return;
    }
    if (!protocolSchemes.contains(uri.scheme)) {
      return;
    }

    final url = _installConfigUrl(uri);
    if (url != null) {
      onProfileLink((url: url, label: null));
    }
  }

  void destroy() {
    if (subscription != null) {
      subscription?.cancel();
      subscription = null;
    }
  }

  factory LinkManager() {
    _instance ??= LinkManager._internal();
    return _instance!;
  }
}

final linkManager = LinkManager();
