import 'dart:async';
import 'dart:convert';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/pages/editor.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/icons/icons.dart';

const _encoder = JsonEncoder.withIndent('  ');

/// A global advanced page: what it edits is read once it opens and written
/// only once sing-box accepts the current profile's run with it.
mixin SingBoxAdvancedEditor<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  SingBoxAdvanced? advanced;

  SingBoxAdvancedSection get section;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final loaded = await ref
        .read(profilesActionProvider.notifier)
        .loadSingBoxAdvanced();
    if (mounted) setState(() => advanced = loaded);
  }

  Future<bool> save(SingBoxAdvanced next) async {
    final saved = await globalState.safeRun<bool>(() async {
      await ref.read(profilesActionProvider.notifier).saveSingBoxAdvanced(next);
      return true;
    }, silence: false);
    if (saved != true) return false;
    if (mounted) setState(() => advanced = next);
    return true;
  }

  Future<bool> put(String key, Object? value) {
    final current = advanced;
    if (current == null) return Future.value(false);
    return save(current.put(section, key, value));
  }

  Widget buildSwitch(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return generateSection(
      atTop: true,
      items: [
        ListItem.toggle(
          title: Text(appLocalizations.globalAdvancedSwitch),
          value: advanced?.enabled(section) ?? false,
          onChanged: advanced == null
              ? null
              : (value) => unawaited(put('enabled', value)),
        ),
      ],
      footer: appLocalizations.globalAdvancedDesc,
    );
  }

  /// Opens [key]'s list in the editor, kept once it reads as a list of
  /// JSON objects [addition] takes and sing-box accepts the run.
  void editJson(String title, String key, SingBoxAddition addition) {
    final items = advanced?.objects(section, key) ?? const [];
    unawaited(
      BaseNavigator.push(
        context,
        EditorPage(
          title: title,
          content: _encoder.convert(items),
          onSave: (_, content) => globalState.safeRun<EditorSaved?>(() async {
            final parsed = addition.parse(await content.readText());
            final current = advanced ?? const SingBoxAdvanced();
            await ref
                .read(profilesActionProvider.notifier)
                .saveSingBoxAdvanced(current.put(section, key, parsed));
            if (mounted) {
              setState(() => advanced = current.put(section, key, parsed));
            }
            return const EditorSaved();
          }, silence: false),
        ),
      ),
    );
  }

  Widget buildJsonRow(
    BuildContext context, {
    required String title,
    required String key,
    required SingBoxAddition addition,
  }) {
    final count = advanced?.objects(section, key).length ?? 0;
    return ListItem(
      title: Text(title),
      trailing: valueText(
        context,
        count > 0 ? '$count' : context.appLocalizations.none,
      ),
      onTap: advanced == null ? null : () => editJson(title, key, addition),
    );
  }
}

Widget valueText(BuildContext context, String text) {
  return Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyle.subheadline
        .of(context)
        .copyWith(color: context.colorScheme.onSurfaceVariant),
  );
}

Widget chevronRow({
  required BuildContext context,
  required String title,
  required VoidCallback? onTap,
}) {
  return ListItem(
    title: Text(title),
    trailing: const GlyphIcon(Glyphs.chevronForward),
    padding: ListItem.chevronPaddingOf(context),
    onTap: onTap,
  );
}
