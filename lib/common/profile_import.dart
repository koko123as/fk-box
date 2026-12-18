import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' show basename, basenameWithoutExtension;

import 'constant.dart';
import 'string.dart';

/// What a file another app opened with MewBox asks to add.
sealed class ImportedProfile {
  final String label;

  const ImportedProfile(this.label);
}

/// A remote profile, added by its url so it downloads and updates as usual.
final class ImportedRemoteProfile extends ImportedProfile {
  final String url;

  const ImportedRemoteProfile({required String label, required this.url})
    : super(label);
}

/// A local profile: the sing-box config itself.
final class ImportedLocalProfile extends ImportedProfile {
  final Uint8List content;

  const ImportedLocalProfile({required String label, required this.content})
    : super(label);
}

/// What libbox's `DecodeProfileContent` reads from an SFA `.bpf` profile, as
/// `LinkPlugin.decodeProfile` hands it over: `name`, `type` (`local` or
/// `remote`), `config` and `url`.
typedef ProfileFileDecoder =
    Future<Map<Object?, Object?>?> Function(String path);

const _linkChannel = MethodChannel('$packageName/link');

Future<Map<Object?, Object?>?> _decodeOnAndroid(String path) =>
    _linkChannel.invokeMapMethod<Object?, Object?>('decodeProfile', path);

/// Reads the profile at [path] as SFA's `BoxProfiles.decode` does: a JSON
/// document is a sing-box config; anything else is tried as a `.bpf` profile.
/// Throws a [FormatException] for a file holding neither.
Future<ImportedProfile> readImportedProfile(
  String path, {
  ProfileFileDecoder decode = _decodeOnAndroid,
}) async {
  final bytes = await File(path).readAsBytes();
  if (_looksLikeJsonDocument(bytes)) {
    return ImportedLocalProfile(
      label: basenameWithoutExtension(path),
      content: bytes,
    );
  }
  final decoded = await decode(path);
  if (decoded == null) {
    throw FormatException('not a sing-box profile', basename(path));
  }
  final name = decoded['name'] as String? ?? '';
  final label = name.trim().isNotEmpty
      ? name.trim()
      : basenameWithoutExtension(path);
  final url = (decoded['url'] as String? ?? '').trim();
  return switch (decoded['type']) {
    'remote' when url.isUrl => ImportedRemoteProfile(label: label, url: url),
    'local' => ImportedLocalProfile(
      label: label,
      content: Uint8List.fromList(
        utf8.encode(decoded['config'] as String? ?? ''),
      ),
    ),
    _ => throw FormatException('unsupported profile type', decoded['type']),
  };
}

bool _looksLikeJsonDocument(Uint8List bytes) {
  var start = 0;
  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    start = 3;
  }
  for (var i = start; i < bytes.length; i++) {
    final byte = bytes[i];
    if (byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D) {
      continue;
    }
    return byte == 0x7B;
  }
  return false;
}
