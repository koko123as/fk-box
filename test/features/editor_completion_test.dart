import 'package:code_forge/code_forge.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/features/editor/editor.dart';
import 'package:flutter_test/flutter_test.dart';

CodeForgeCompletion? _complete(
  String document, {
  Set<String> words = const {},
}) {
  final caret = document.indexOf('|');
  final text = document.replaceFirst('|', '');
  final lines = text.substring(0, caret).split('\n');
  final line = lines.length - 1;
  return editorCompletionSource(Language.javaScript)!(
    CodeForgeCompletionRequest(
      lines: text.split('\n'),
      version: 1,
      line: line,
      lineText: text.split('\n')[line],
      column: lines.last.length,
      documentWords: words,
    ),
  );
}

List<String> _labels(CodeForgeCompletion? completion) => [
  for (final suggestion in completion?.suggestions ?? const [])
    suggestion.label,
];

String? _inserted(CodeForgeCompletion? completion, String label) => completion!
    .suggestions
    .firstWhere((suggestion) => suggestion.label == label)
    .snippet
    ?.body;

void main() {
  test('YAML and the other document languages get no completion', () {
    for (final language in Language.values) {
      if (language == Language.javaScript) continue;
      expect(editorCompletionSource(language), isNull);
    }
  });

  group('script', () {
    CodeForgeCompletion? script(
      String document, {
      Set<String> words = const {},
    }) => _complete(document, words: words);

    test('completes config members, bracketing the dashed ones', () {
      final completion = script('const main = (config) => {\n  config.prox|');
      expect(completion!.prefix, '.prox');
      expect(_labels(completion), containsAll(['proxies', 'proxy-groups']));
      expect(_inserted(completion, 'proxy-groups'), "['proxy-groups']");
      expect(_inserted(completion, 'proxies'), '.proxies');
      expect(_labels(script("config['proxy-p|")).first, 'proxy-providers');
    });

    test('completes known values inside a string', () {
      expect(_labels(script("({ type: 'vm|")), ['vmess']);
      expect(
        _labels(script("p.type === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria', 'hysteria2-realm']),
      );
      expect(
        _labels(script("proxy.type === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria']),
      );
      expect(
        _labels(script("proxy?.type === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria']),
      );
      expect(
        _labels(script("proxy?.['type'] === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria']),
      );
      expect(
        _labels(script("listener.type === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria2-realm']),
      );
      expect(
        _labels(script("group.type === 's|")),
        unorderedEquals(['select', 'smart']),
      );
      expect(_labels(script("group.type === 'hyst|")), isEmpty);
      expect(_labels(script("proxyProvider.type === 'ht|")), ['http']);
      expect(_labels(script("proxyProvider.type === 'vm|")), isEmpty);
      expect(_labels(script("config.mode === 'h|")), isEmpty);
      expect(_labels(script("config.mode === 'a|")), isEmpty);
      expect(
        _labels(script("config.proxies[0].type === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria']),
      );
      expect(
        _labels(script("config.proxies?.[0]?.type === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria']),
      );
      expect(
        _labels(script("proxy['type'] === 'hyst|")),
        unorderedEquals(['hysteria2', 'hysteria']),
      );
    });

    test('completes methods with their parentheses', () {
      final completion = script('config.proxies.fil|');
      expect(_labels(completion).first, 'filter');
      expect(_inserted(completion, 'filter'), r'filter($0)');
    });

    test('completes object keys only inside an object literal', () {
      final object = script('proxies.push({\n  name: "a",\n  skip|');
      expect(_labels(object), ['skip-cert-verify']);
      expect(_inserted(object, 'skip-cert-verify'), "'skip-cert-verify': ");
      final block = script('if (ok) {\n  ret|');
      expect(_labels(block), ['return']);
    });

    test('completes keywords, globals and document words', () {
      expect(
        _labels(script('con|', words: {'connections'})),
        unorderedEquals([
          'const',
          'config',
          'console',
          'continue',
          'connections',
        ]),
      );
      expect(script("const a = 'con|"), isNull);
      expect(script('// con|'), isNull);
    });
  });
}
