import 'dart:convert';

import 'package:mew_box/common/exception.dart';
import 'package:flutter/foundation.dart';
import 'package:rust_api/rust_api.dart';

typedef ScriptEvaluator =
    Future<String> Function({required String script, required String config});

@visibleForTesting
ScriptEvaluator scriptEvaluator = evaluateScript;

/// Runs `main(config)` of [scriptContent] on the sing-box [config] and returns
/// the object it produced, which replaces the config whole.
Future<Map<String, Object?>> handleEvaluate(
  String scriptContent,
  Map<String, Object?> config,
) async {
  final input = await compute(_encodeConfig, config);
  final String result;
  try {
    result = await scriptEvaluator(script: scriptContent, config: input);
  } catch (e) {
    final message = e.toString();
    if (message.contains('must return a JSON object')) {
      throw const ProfileConfigException(ProfileConfigError.scriptNotObject);
    }
    throw ProfileConfigException(ProfileConfigError.scriptFailed, message);
  }
  return compute(_decodeConfig, result);
}

String _encodeConfig(Map<String, Object?> config) => jsonEncode(config);

Map<String, Object?> _decodeConfig(String result) {
  final Object? decoded;
  try {
    decoded = jsonDecode(result);
  } on FormatException catch (error) {
    throw ProfileConfigException(
      ProfileConfigError.scriptNotJson,
      error.message,
    );
  }
  if (decoded is! Map<String, Object?>) {
    throw const ProfileConfigException(ProfileConfigError.scriptNotObject);
  }
  return decoded;
}
