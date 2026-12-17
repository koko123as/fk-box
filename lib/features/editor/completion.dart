import 'package:code_forge/code_forge.dart' show CodeForgeCompletionSource;
import 'package:mew_box/enum/enum.dart';

import 'script_completion.dart';

CodeForgeCompletionSource? editorCompletionSource(Language language) =>
    switch (language) {
      Language.javaScript => ScriptCompletionSource().call,
      Language.yaml ||
      Language.json ||
      Language.ini ||
      Language.xml ||
      Language.text => null,
    };
