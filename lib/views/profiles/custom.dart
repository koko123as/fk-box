import 'package:mew_box/common/common.dart';
import 'package:mew_box/pages/editor.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'edit.dart';

const customProfileTemplate = '''{
  "log": {
    "level": "info"
  },
  "inbounds": [],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ],
  "route": {
    "final": "direct"
  }
}
''';

/// A local profile the user writes, as SFA's Create New makes one: a name
/// is asked for when the title is left blank, and sing-box checks the JSON
/// before the profile is added, keeping the editor open when it refuses.
class CustomProfileEditor extends ConsumerWidget {
  const CustomProfileEditor({super.key});

  Future<String?> _askName() async {
    final appLocalizations = currentAppLocalizations;
    final name = await dialogs.showCommonDialog<String>(
      child: InputDialog(
        title: appLocalizations.save,
        value: '',
        hintText: appLocalizations.profileNameNullValidationDesc,
        inputFormatters: TextInputLimits.limit(TextInputLimits.name),
        validator: (value) =>
            validateProfileName(appLocalizations, value?.trim()),
      ),
    );
    return name?.trim();
  }

  Future<EditorSaved?> _save(
    ProfilesAction profilesAction,
    String title,
    EditorContent content,
  ) async {
    var label = title.trim();
    if (label.isEmpty) label = await _askName() ?? '';
    if (label.isEmpty) return null;
    final bytes = await content.readBytes();
    final added = await globalState.safeRun<bool>(() async {
      await profilesAction.addCustomProfile(label, bytes);
      return true;
    }, silence: false);
    return added == true ? const EditorSaved() : null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAction = ref.read(profilesActionProvider.notifier);
    return EditorPage(
      title: '',
      titleEditable: true,
      content: customProfileTemplate,
      onSave: (title, content) => _save(profilesAction, title, content),
    );
  }
}
