import 'package:code_forge/code_forge.dart'
    show
        CodeForgeCompletion,
        CodeForgeCompletionRequest,
        CodeForgeSnippet,
        CodeForgeSuggestion;

import 'completion_matcher.dart';

final _member = RegExp(r'([\w$]+|[\])])\s*(\.\s*([\w$]*))$');
final _word = RegExp(r'[\w$]+$');

const _keywords = [
  'const',
  'let',
  'return',
  'function',
  'if',
  'else',
  'for',
  'of',
  'in',
  'while',
  'break',
  'continue',
  'switch',
  'case',
  'default',
  'new',
  'typeof',
  'instanceof',
  'true',
  'false',
  'null',
  'undefined',
  'try',
  'catch',
  'finally',
  'throw',
  'delete',
  'async',
  'await',
];

const _globals = [
  'config',
  'console',
  'JSON',
  'Object',
  'Array',
  'RegExp',
  'Math',
  'String',
  'Number',
  'Boolean',
  'Date',
  'Set',
  'Map',
  'parseInt',
  'parseFloat',
  'encodeURIComponent',
  'decodeURIComponent',
];

const _globalMembers = {
  'console': ['log', 'info', 'warn', 'error'],
  'JSON': ['stringify', 'parse'],
  'Object': ['keys', 'values', 'entries', 'assign', 'fromEntries'],
  'Array': ['isArray', 'from', 'of'],
  'Math': ['max', 'min', 'floor', 'ceil', 'round', 'random', 'abs'],
  'Number': ['isInteger', 'isNaN', 'parseInt', 'parseFloat'],
  'String': ['fromCharCode'],
};

const _methods = {
  'Array': [
    'filter',
    'map',
    'forEach',
    'find',
    'findIndex',
    'some',
    'every',
    'includes',
    'indexOf',
    'push',
    'unshift',
    'splice',
    'slice',
    'concat',
    'join',
    'sort',
    'reverse',
    'reduce',
    'flatMap',
  ],
  'String': [
    'replace',
    'replaceAll',
    'startsWith',
    'endsWith',
    'includes',
    'split',
    'trim',
    'toLowerCase',
    'toUpperCase',
    'match',
    'test',
  ],
};

const _properties = ['length'];

class ScriptCompletionSource {
  CodeForgeCompletion? call(CodeForgeCompletionRequest request) {
    final before = request.textBeforeCaret;
    if (_inComment(before) || _inString(before)) {
      return null;
    }
    if (_member.firstMatch(before) case final match?) {
      return _memberCompletion(match[1]!, match[3]!);
    }
    final typed = _word.stringMatch(before);
    if (typed == null || RegExp(r'^\d').hasMatch(typed)) {
      return null;
    }
    return completeFrom(typed, [
      ..._keywords.map(_plain),
      ..._globals.map(_plain),
      ...request.documentWords.map(_plain),
    ]);
  }

  CodeForgeCompletion? _memberCompletion(String target, String typed) {
    if (typed.isEmpty) {
      return null;
    }
    final globalMembers = _globalMembers[target];
    if (globalMembers != null) {
      return completeFrom(typed, globalMembers.map(_method(target)));
    }
    return completeFrom(typed, [
      for (final MapEntry(key: owner, value: names) in _methods.entries)
        ...names.map(_method(owner)),
      ..._properties.map(_plain),
    ]);
  }
}

bool _inComment(String before) {
  final index = before.indexOf('//');
  return index >= 0 && !_inString(before.substring(0, index));
}

bool _inString(String before) {
  String? quote;
  for (var i = 0; i < before.length; i++) {
    final char = before[i];
    if (quote != null) {
      if (char == r'\') {
        i++;
      } else if (char == quote) {
        quote = null;
      }
    } else if (char == "'" || char == '"' || char == '`') {
      quote = char;
    }
  }
  return quote != null;
}

CodeForgeSuggestion _plain(String label) => CodeForgeSuggestion(label: label);

CodeForgeSuggestion Function(String) _method(String owner) =>
    (name) => CodeForgeSuggestion(
      label: name,
      detail: owner,
      snippet: CodeForgeSnippet('$name(\$0)'),
    );
