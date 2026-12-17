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

    test('completes methods with their parentheses', () {
      final completion = script('config.proxies.fil|');
      expect(_labels(completion).first, 'filter');
      expect(_inserted(completion, 'filter'), r'filter($0)');
    });

    test('completes keywords, not object keys, inside a block', () {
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
