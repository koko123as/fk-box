import 'dart:convert';

import 'package:mew_box/common/exception.dart';
import 'package:flutter/foundation.dart';
import 'package:rust_api/rust_api.dart';

typedef ScriptEvaluator =
    Future<String> Function({required String script, required String config});

@visibleForTesting
ScriptEvaluator scriptEvaluator = evaluateScript;

Future<Map<String, dynamic>> handleEvaluate(
  String scriptContent,
  Map<String, dynamic> config,
) async {
  final input = await compute(_encodeConfig, config);
  final String result;
  try {
    result = await scriptEvaluator(script: scriptContent, config: input);
  } catch (e) {
    throw MessageException(e.toString());
  }
  return compute(_decodeConfig, result);
}

String _encodeConfig(Map<String, dynamic> config) => json.encode({
  ...config,
  'proxy-providers': config['proxy-providers'] ?? {},
});

Map<String, dynamic> _decodeConfig(String result) {
  final decoded = json.decode(result);
  if (decoded is! Map<String, dynamic>) {
    throw const MessageException(
      'script did not return a configuration object',
    );
  }
  return decoded;
}
