import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/pages/editor.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/config/scripts.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/icons/icons.dart';

const _encoder = JsonEncoder.withIndent('  ');

/// What a profile's run adds to it, as FlClash's Extend page holds a
/// profile's script and added rules: the additions, the JSON override and
/// the script, each saved only once sing-box accepts the run it makes.
class ProfileExtendView extends ConsumerStatefulWidget {
  final int profileId;

  const ProfileExtendView({super.key, required this.profileId});

  @override
  ConsumerState<ProfileExtendView> createState() => _ProfileExtendViewState();
}

class _ProfileExtendViewState extends ConsumerState<ProfileExtendView> {
  late final _profilesAction = ref.read(profilesActionProvider.notifier);
  Map<String, Object?>? _extend;

  /// The saved extension is no object, so no save may replace it.
  ProfileConfigException? _unreadable;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final file = File(await appPath.getSingBoxExtendPath(widget.profileId));
    var extend = const <String, Object?>{};
    ProfileConfigException? unreadable;
    if (await file.exists()) {
      try {
        extend = editableSingBoxExtend(await file.readAsString());
      } on ProfileConfigException catch (error) {
        unreadable = error;
      }
    }
    if (!mounted) return;
    setState(() {
      _extend = extend;
      _unreadable = unreadable;
    });
  }

  Future<EditorSaved?> _saveAddition(
    SingBoxAddition addition,
    EditorContent content,
  ) async {
    if (_unreadable case final error?) throw error;
    final extend = _extend ?? const {};
    final next = addition.put(extend, addition.parse(await content.readText()));
    final source = next.isEmpty ? '' : _encoder.convert(next);
    await _profilesAction.checkExtension(widget.profileId, extend: source);
    await _profilesAction.saveSingBoxExtend(widget.profileId, source);
    if (mounted) setState(() => _extend = next);
    return const EditorSaved();
  }

  void _editAddition(SingBoxAddition addition) {
    final items = addition.of(_extend ?? const {});
    unawaited(
      BaseNavigator.push(
        context,
        EditorPage(
          title: addition.label,
          content: _encoder.convert(items),
          onSave: (_, content) => globalState.safeRun<EditorSaved?>(
            () => _saveAddition(addition, content),
            silence: false,
          ),
        ),
      ),
    );
  }

  Future<EditorSaved?> _saveOverride(EditorContent content) async {
    final source = await content.readText();
    if (source.trim().isNotEmpty) parseSingBoxOverride(source);
    await _profilesAction.checkExtension(widget.profileId, override: source);
    await _profilesAction.saveSingBoxOverride(widget.profileId, source);
    return const EditorSaved();
  }

  Future<void> _editOverride() async {
    final path = await appPath.getSingBoxOverridePath(widget.profileId);
    if (!mounted) return;
    unawaited(
      BaseNavigator.push(
        context,
        EditorPage(
          title: context.appLocalizations.jsonOverride,
          load: () => openEditorFile(path, ifMissing: '{}'),
          onSave: (_, content) => globalState.safeRun<EditorSaved?>(
            () => _saveOverride(content),
            silence: false,
          ),
        ),
      ),
    );
  }

  Widget _buildAddition(BuildContext context, SingBoxAddition addition) {
    final count = addition.of(_extend ?? const {}).length;
    return ListItem(
      title: Text(addition.label),
      trailing: Text(
        count > 0 ? '$count' : context.appLocalizations.none,
        style: AppTextStyle.subheadline
            .of(context)
            .copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
      onTap: _extend == null ? null : () => _editAddition(addition),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final scriptId = ref.watch(
      profilesProvider.select(
        (profiles) => profiles.getProfile(widget.profileId)?.scriptId,
      ),
    );
    final scripts = ref.watch(scriptsProvider).value ?? const <Script>[];
    final labels = {for (final script in scripts) script.id: script.label};
    return Scaffold(
      title: appLocalizations.extend,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: appLocalizations.extendAdditions,
            atTop: true,
            items: [
              for (final addition in SingBoxAddition.values)
                _buildAddition(context, addition),
            ],
            footer: appLocalizations.extendAdditionsDesc,
          ),
          generateSection(
            items: [
              ListItem(
                title: Text(appLocalizations.jsonOverride),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                padding: ListItem.chevronPaddingOf(context),
                onTap: _editOverride,
              ),
            ],
            footer: appLocalizations.jsonOverrideDesc,
          ),
          generateSection(
            title: appLocalizations.script,
            last: true,
            items: [
              ListItem<int?>.options(
                title: Text(appLocalizations.extendScript),
                options: [null, ...labels.keys],
                sectionStarts: {...labels.keys.take(1)},
                value: labels.containsKey(scriptId) ? scriptId : null,
                textBuilder: (id) => labels[id] ?? appLocalizations.none,
                onChanged: (id) => ref
                    .read(scriptsActionProvider.notifier)
                    .useScript(widget.profileId, id),
              ),
              ListItem.open(
                title: Text(appLocalizations.goToConfigureScript),
                widget: const ScriptsView(),
              ),
            ],
            footer: appLocalizations.extendScriptDesc,
          ),
        ],
      ),
    );
  }
}
