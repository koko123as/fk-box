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

/// Dropped once drained: a future kept past its zone schedules there.
Future<void>? _saving;

Future<T> _serialized<T>(Future<T> Function() run) {
  final result = _saving?.then((_) => run()) ?? Future.sync(run);
  final done = result.then<void>((_) {}, onError: (_) {});
  _saving = done;
  void release() {
    if (identical(_saving, done)) _saving = null;
  }

  unawaited(done.whenComplete(release));
  return result;
}

/// A global advanced page: each save changes the file as it stands, written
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

  Future<SingBoxAdvanced> _write(
    SingBoxAdvanced Function(SingBoxAdvanced current) change,
  ) {
    final action = ref.read(profilesActionProvider.notifier);
    return _serialized(() async {
      final next = change(await action.loadSingBoxAdvanced());
      await action.saveSingBoxAdvanced(next);
      return next;
    });
  }

  Future<bool> update(
    SingBoxAdvanced Function(SingBoxAdvanced current) change,
  ) async {
    final saved = await globalState.safeRun<SingBoxAdvanced>(
      () => _write(change),
      silence: false,
    );
    if (saved == null) return false;
    if (mounted) setState(() => advanced = saved);
    return true;
  }

  Future<bool> put(String key, Object? value) {
    if (advanced == null) return Future.value(false);
    return update((current) => current.put(section, key, value));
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
            final saved = await _write(
              (current) => current.put(section, key, parsed),
            );
            if (mounted) setState(() => advanced = saved);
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
