import 'dart:convert';

import 'package:mew_box/common/exception.dart';
import 'package:mew_box/common/javascript.dart';
import 'package:flutter_test/flutter_test.dart';

Matcher _kind(ProfileConfigError kind, [Object? detail]) {
  final matcher = isA<ProfileConfigException>().having(
    (error) => error.kind,
    'kind',
    kind,
  );
  return detail == null
      ? matcher
      : matcher.having((error) => error.detail, 'detail', detail);
}

void main() {
  late List<({String script, String config})> calls;
  final engine = scriptEvaluator;

  setUp(() {
    calls = [];
  });

  tearDown(() {
    scriptEvaluator = engine;
  });

  void answerWith(String result) {
    scriptEvaluator = ({required String script, required String config}) async {
      calls.add((script: script, config: config));
      return result;
    };
  }

  test(
    'passes the config as JSON and returns what the script produced',
    () async {
      answerWith(
        json.encode({
          'route': {'final': 'hk'},
        }),
      );

      final result = await handleEvaluate('main', {
        'route': {'final': 'direct'},
      });

      expect(result, {
        'route': {'final': 'hk'},
      });
      expect(json.decode(calls.single.config), {
        'route': {'final': 'direct'},
      });
      expect(calls.single.script, 'main');
    },
  );

  test('hands the script the config without adding anything', () async {
    answerWith('{}');

    await handleEvaluate('main', {'outbounds': []});

    expect(json.decode(calls.single.config), {'outbounds': []});
  });

  test('reports what the engine threw', () async {
    scriptEvaluator = ({required String script, required String config}) async {
      throw Exception('ReferenceError: outbounds is not defined');
    };

    await expectLater(
      handleEvaluate('main', {}),
      throwsA(
        _kind(
          ProfileConfigError.scriptFailed,
          'Exception: ReferenceError: outbounds is not defined',
        ),
      ),
    );
  });

  test('names the engine refusing a non-object result', () async {
    scriptEvaluator = ({required String script, required String config}) async {
      throw 'main() must return a JSON object';
    };

    await expectLater(
      handleEvaluate('main', {}),
      throwsA(_kind(ProfileConfigError.scriptNotObject)),
    );
  });

  test('rejects a result that is not a configuration object', () async {
    answerWith(json.encode([1, 2, 3]));

    await expectLater(
      handleEvaluate('main', {}),
      throwsA(_kind(ProfileConfigError.scriptNotObject)),
    );
  });

  test('rejects a result that is not JSON', () async {
    answerWith('{');

    await expectLater(
      handleEvaluate('main', {}),
      throwsA(_kind(ProfileConfigError.scriptNotJson, isNotEmpty)),
    );
  });
}
