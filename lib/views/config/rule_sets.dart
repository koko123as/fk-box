import 'dart:async';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/features/form/form.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'advanced_editor.dart';

const _ruleSets = SingBoxAdvancedSection.ruleSets;

/// A remote or local rule set the form edits; an inline one is JSON only.
typedef SingBoxRuleSetDraft = ({
  String tag,
  String type,
  String format,
  String source,
  String detour,
  String interval,
});

SingBoxRuleSetDraft? singBoxRuleSetDraftOf(Map<String, Object?> ruleSet) {
  String text(String key) => switch (ruleSet[key]) {
    final String value => value,
    _ => '',
  };
  final type = text('type');
  if (type != 'remote' && type != 'local') return null;
  const known = {
    'tag',
    'type',
    'format',
    'url',
    'path',
    'download_detour',
    'update_interval',
  };
  if (!ruleSet.keys.every(known.contains)) return null;
  return (
    tag: text('tag'),
    type: type,
    format: text('format').isEmpty ? 'binary' : text('format'),
    source: text(type == 'remote' ? 'url' : 'path'),
    detour: text('download_detour'),
    interval: text('update_interval'),
  );
}

Map<String, Object?>? singBoxRuleSetOf(SingBoxRuleSetDraft draft) {
  if (draft.tag.isEmpty || draft.source.isEmpty) return null;
  final remote = draft.type == 'remote';
  return {
    'tag': draft.tag,
    'type': draft.type,
    'format': draft.format,
    remote ? 'url' : 'path': draft.source,
    if (remote && draft.detour.isNotEmpty) 'download_detour': draft.detour,
    if (remote && draft.interval.isNotEmpty) 'update_interval': draft.interval,
  };
}

/// FlClash's rule providers as sing-box `route.rule_set`, added to every
/// profile for the added rules and DNS rules to name.
class RuleSetsView extends ConsumerStatefulWidget {
  const RuleSetsView({super.key});

  @override
  ConsumerState<RuleSetsView> createState() => _RuleSetsViewState();
}

class _RuleSetsViewState extends ConsumerState<RuleSetsView>
    with SingBoxAdvancedEditor<RuleSetsView> {
  @override
  SingBoxAdvancedSection get section => _ruleSets;

  String? _coreDirectory;

  @override
  void initState() {
    super.initState();
    if (system.isDesktop) unawaited(_loadCoreDirectory());
  }

  Future<void> _loadCoreDirectory() async {
    final directory = await appPath.singBoxDirPath;
    if (mounted) setState(() => _coreDirectory = directory);
  }

  List<Map<String, Object?>> get _items =>
      advanced?.objects(_ruleSets, 'items') ?? const [];

  bool _outside(Map<String, Object?> ruleSet) {
    final directory = _coreDirectory;
    final path = ruleSet['path'];
    return directory != null &&
        ruleSet['type'] == 'local' &&
        path is String &&
        singBoxRuleSetOutside(path, directory);
  }

  Future<void> _edit([int? index]) async {
    final items = _items;
    final ruleSet = index == null ? null : items[index];
    final draft = ruleSet == null ? null : singBoxRuleSetDraftOf(ruleSet);
    if (ruleSet != null && draft == null) {
      editJson(
        context.appLocalizations.ruleSets,
        'items',
        SingBoxAddition.ruleSets,
      );
      return;
    }
    final tags = await ref
        .read(profilesActionProvider.notifier)
        .currentSingBoxTags();
    if (!mounted) return;
    final next = await showFormSheet<Map<String, Object?>>(
      context: context,
      builder: (_) => SingBoxRuleSetForm(
        draft: draft,
        outbounds: tags.outbounds,
        coreDirectory: _coreDirectory,
        taken: {
          for (final (i, item) in items.indexed)
            if (i != index && item['tag'] is String) item['tag'] as String,
        },
      ),
    );
    if (next == null || !mounted) return;
    final updated = [...items];
    if (index == null) {
      updated.add(next);
    } else {
      updated[index] = next;
    }
    await put('items', updated);
  }

  Future<void> _delete(int index) async {
    final appLocalizations = context.appLocalizations;
    final res = await dialogs.showMessage(
      title: appLocalizations.tip,
      message: TextSpan(
        text: appLocalizations.deleteTip(appLocalizations.ruleSets),
      ),
      destructive: true,
      confirmText: appLocalizations.delete,
    );
    if (res != true || !mounted) return;
    await put('items', [..._items]..removeAt(index));
  }

  Widget _buildRuleSet(BuildContext context, int index) {
    final appLocalizations = context.appLocalizations;
    final ruleSet = _items[index];
    final tag = ruleSet['tag'];
    final type = ruleSet['type'];
    final format = ruleSet['format'];
    return ContextMenuRegion(
      menuItems: [
        PopupMenuItem(
          glyph: AppGlyphs.edit,
          label: appLocalizations.edit,
          onPressed: () => unawaited(_edit(index)),
        ),
        PopupMenuItem(
          danger: true,
          glyph: AppGlyphs.delete,
          label: appLocalizations.delete,
          onPressed: () => unawaited(_delete(index)),
        ),
      ],
      child: ListItem(
        title: Text(tag is String ? tag : '-'),
        subtitle: Text([type, format].whereType<String>().join(' · ')),
        onTap: () => unawaited(_edit(index)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final items = _items;
    return Scaffold(
      title: appLocalizations.ruleSets,
      isLoading: advanced == null,
      actions: [
        IconButton(
          tooltip: appLocalizations.add,
          onPressed: advanced == null ? null : () => unawaited(_edit()),
          icon: const GlyphIcon(AppGlyphs.addCircle),
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 16 + context.bottomInset,
        ),
        children: [
          buildSwitch(context),
          generateSection(
            title: appLocalizations.ruleSets,
            items: [
              for (var index = 0; index < items.length; index++)
                _buildRuleSet(context, index),
            ],
            footer: [
              appLocalizations.ruleSetsDesc,
              if (items.any(_outside)) appLocalizations.ruleSetOutsideTip,
            ].join('\n'),
          ),
          generateSection(
            last: true,
            items: [
              buildJsonRow(
                context,
                title: appLocalizations.editAsJson,
                key: 'items',
                addition: SingBoxAddition.ruleSets,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

typedef PickedRuleSet = ({String name, List<int> bytes});

Future<PickedRuleSet?> _pickRuleSetFile() async {
  final file = await globalState.safeRun(picker.pickerFile);
  if (file == null) return null;
  return (name: file.name, bytes: await file.readBytes());
}

class SingBoxRuleSetForm extends StatefulWidget {
  final SingBoxRuleSetDraft? draft;
  final List<String> outbounds;
  final Set<String> taken;

  /// The desktop core's working directory, which a picked file is copied to.
  final String? coreDirectory;
  final Future<PickedRuleSet?> Function() pickFile;

  const SingBoxRuleSetForm({
    super.key,
    this.draft,
    this.outbounds = const [],
    this.taken = const {},
    this.coreDirectory,
    this.pickFile = _pickRuleSetFile,
  });

  @override
  State<SingBoxRuleSetForm> createState() => _SingBoxRuleSetFormState();
}

class _SingBoxRuleSetFormState extends State<SingBoxRuleSetForm> {
  late SingBoxRuleSetDraft _draft =
      widget.draft ??
      (
        tag: '',
        type: 'remote',
        format: 'binary',
        source: '',
        detour: '',
        interval: '',
      );
  String? _error;

  void _update({
    String? tag,
    String? type,
    String? format,
    String? source,
    String? detour,
    String? interval,
  }) {
    setState(() {
      _draft = (
        tag: tag ?? _draft.tag,
        type: type ?? _draft.type,
        format: format ?? _draft.format,
        source: source ?? _draft.source,
        detour: detour ?? _draft.detour,
        interval: interval ?? _draft.interval,
      );
    });
  }

  Future<void> _import(String directory) async {
    final picked = await widget.pickFile();
    if (picked == null || !mounted) return;
    final path = await globalState.safeRun(
      () => importSingBoxRuleSet(picked.name, picked.bytes, directory),
    );
    if (path == null || !mounted) return;
    _update(source: path, format: singBoxRuleSetFormatOf(path));
  }

  void _submit() {
    final appLocalizations = context.appLocalizations;
    if (widget.taken.contains(_draft.tag)) {
      setState(() => _error = appLocalizations.existsTip(appLocalizations.tag));
      return;
    }
    final ruleSet = singBoxRuleSetOf(_draft);
    if (ruleSet == null) {
      final missing = _draft.tag.isEmpty
          ? appLocalizations.tag
          : _draft.type == 'remote'
          ? appLocalizations.url
          : appLocalizations.ruleSetPath;
      setState(() => _error = appLocalizations.emptyTip(missing));
      return;
    }
    Navigator.of(context).pop(ruleSet);
  }

  Widget _input(
    BuildContext context, {
    required String title,
    required String value,
    required ValueChanged<String> onChanged,
    bool required = false,
  }) {
    final appLocalizations = context.appLocalizations;
    return ListItem.input(
      title: Text(title),
      trailing: valueText(
        context,
        value.isNotEmpty
            ? value
            : required
            ? appLocalizations.required
            : appLocalizations.optional,
      ),
      dialogTitle: title,
      value: value,
      keyboardType: TextInputType.url,
      onChanged: (next) {
        if (next != null) onChanged(next.trim());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final remote = _draft.type == 'remote';
    final directory = widget.coreDirectory;
    return FormPage(
      title: widget.draft == null
          ? appLocalizations.add
          : appLocalizations.edit,
      onSave: _submit,
      error: _error,
      children: [
        generateSection(
          items: [
            _input(
              context,
              title: appLocalizations.tag,
              value: _draft.tag,
              required: true,
              onChanged: (tag) => _update(tag: tag),
            ),
            ListItem<String>.options(
              title: Text(appLocalizations.entryType),
              options: const ['remote', 'local'],
              value: _draft.type,
              textBuilder: (type) => type,
              onChanged: (type) => _update(type: type),
            ),
            ListItem<String>.options(
              title: Text(appLocalizations.ruleSetFormat),
              options: const ['binary', 'source'],
              value: _draft.format,
              textBuilder: (format) => format,
              onChanged: (format) => _update(format: format),
            ),
            _input(
              context,
              title: remote
                  ? appLocalizations.url
                  : appLocalizations.ruleSetPath,
              value: _draft.source,
              required: true,
              onChanged: (source) => _update(source: source),
            ),
          ],
        ),
        if (!remote && directory != null)
          generateSection(
            last: true,
            items: [
              ListItem(
                title: Text(appLocalizations.importFile),
                onTap: () => unawaited(_import(directory)),
              ),
            ],
            footer: singBoxRuleSetOutside(_draft.source, directory)
                ? appLocalizations.ruleSetOutsideTip
                : appLocalizations.ruleSetImportDesc,
          ),
        if (remote)
          generateSection(
            last: true,
            items: [
              ListItem<String>.options(
                title: Text(appLocalizations.downloadDetour),
                options: [
                  '',
                  ...{
                    ...widget.outbounds,
                    _draft.detour,
                  }.where((tag) => tag.isNotEmpty),
                ],
                value: _draft.detour,
                textBuilder: (tag) =>
                    tag.isEmpty ? appLocalizations.defaultText : tag,
                onChanged: (detour) => _update(detour: detour),
              ),
              _input(
                context,
                title: appLocalizations.interval,
                value: _draft.interval,
                onChanged: (interval) => _update(interval: interval),
              ),
            ],
          ),
      ],
    );
  }
}
