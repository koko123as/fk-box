import 'dart:async';
import 'dart:convert';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/core/singbox/config.dart';
import 'package:mew_box/features/form/form.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'advanced_editor.dart';

const _rules = SingBoxAdvancedSection.rules;

const _listTypes = [
  'domain',
  'domain_suffix',
  'domain_keyword',
  'domain_regex',
  'ip_cidr',
  'source_ip_cidr',
  'port',
  'port_range',
  'process_name',
  'package_name',
  'network',
  'protocol',
  'rule_set',
];

const singBoxRuleTypes = [..._listTypes, 'ip_is_private', 'clash_mode'];

const singBoxRuleActions = ['route', 'reject', 'hijack-dns'];

/// A route rule the form edits: one match and what it does.
typedef SingBoxRuleDraft = ({
  String type,
  String value,
  String action,
  String outbound,
});

/// Null for a rule the form cannot show, which is edited as JSON instead.
SingBoxRuleDraft? singBoxRuleDraftOf(Map<String, Object?> rule) {
  final action = rule['action'] ?? 'route';
  final outbound = rule['outbound'] ?? '';
  if (action is! String || !singBoxRuleActions.contains(action)) return null;
  if (outbound is! String) return null;
  final keys = rule.keys.where((key) => key != 'action' && key != 'outbound');
  if (keys.length != 1 || !singBoxRuleTypes.contains(keys.single)) {
    return null;
  }
  final type = keys.single;
  final value = switch (rule[type]) {
    final String text => text,
    final int port => '$port',
    true when type == 'ip_is_private' => '',
    final List<Object?> items
        when items.every((item) => item is String || item is int) =>
      items.join(', '),
    _ => null,
  };
  if (value == null) return null;
  return (type: type, value: value, action: action, outbound: outbound);
}

/// The rule [draft] stands for, or null while its value does not fit its
/// type.
Map<String, Object?>? singBoxRuleOf(SingBoxRuleDraft draft) {
  final values = splitSingBoxValues(draft.value);
  final Object match;
  switch (draft.type) {
    case 'ip_is_private':
      match = true;
    case 'clash_mode':
      if (draft.value.trim().isEmpty) return null;
      match = draft.value.trim();
    case 'port':
      final ports = values.map(int.tryParse).toList();
      if (ports.isEmpty || ports.contains(null)) return null;
      match = ports;
    default:
      if (values.isEmpty) return null;
      match = values;
  }
  if (draft.action == 'route' && draft.outbound.isEmpty) return null;
  return {
    draft.type: match,
    if (draft.action == 'route')
      'outbound': draft.outbound
    else
      'action': draft.action,
  };
}

/// FlClash's Added rules page as sing-box route rules, put ahead of every
/// profile's own.
class AddedRulesView extends ConsumerStatefulWidget {
  const AddedRulesView({super.key});

  @override
  ConsumerState<AddedRulesView> createState() => _AddedRulesViewState();
}

class _AddedRulesViewState extends ConsumerState<AddedRulesView>
    with SingBoxAdvancedEditor<AddedRulesView> {
  @override
  SingBoxAdvancedSection get section => _rules;

  List<Map<String, Object?>> get _items =>
      advanced?.objects(_rules, 'items') ?? const [];

  Future<void> _edit([int? index]) async {
    final items = _items;
    final rule = index == null ? null : items[index];
    final draft = rule == null ? null : singBoxRuleDraftOf(rule);
    if (rule != null && draft == null) {
      editJson(context.appLocalizations.addedRules, 'items', _routeRules);
      return;
    }
    final tags = await ref
        .read(profilesActionProvider.notifier)
        .currentSingBoxTags();
    if (!mounted) return;
    final globals = singBoxTagsOf(
      applySingBoxAdvanced(const {}, advanced ?? const SingBoxAdvanced()),
    );
    final next = await showFormSheet<Map<String, Object?>>(
      context: context,
      builder: (_) => SingBoxRuleForm(
        draft: draft,
        outbounds: {...tags.outbounds, ...globals.outbounds}.toList(),
        ruleSets: {...tags.ruleSets, ...globals.ruleSets}.toList(),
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
        text: appLocalizations.deleteTip(appLocalizations.rule),
      ),
      destructive: true,
      confirmText: appLocalizations.delete,
    );
    if (res != true || !mounted) return;
    await put('items', [..._items]..removeAt(index));
  }

  Widget _buildRule(BuildContext context, int index) {
    final appLocalizations = context.appLocalizations;
    final rule = _items[index];
    final draft = singBoxRuleDraftOf(rule);
    final target = draft == null
        ? null
        : draft.action == 'route'
        ? draft.outbound
        : draft.action;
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
        title: Text(
          draft == null ? jsonEncode(rule) : '${draft.type}: ${draft.value}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: target == null ? null : Text(target),
        onTap: () => unawaited(_edit(index)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final items = _items;
    return Scaffold(
      title: appLocalizations.addedRules,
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
            title: appLocalizations.rules,
            items: [
              for (var index = 0; index < items.length; index++)
                _buildRule(context, index),
            ],
            footer: appLocalizations.addedRulesDesc,
          ),
          generateSection(
            last: true,
            items: [
              buildJsonRow(
                context,
                title: appLocalizations.editAsJson,
                key: 'items',
                addition: _routeRules,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const _routeRules = SingBoxAddition.routeRules;

class SingBoxRuleForm extends StatefulWidget {
  final SingBoxRuleDraft? draft;
  final List<String> outbounds;
  final List<String> ruleSets;

  const SingBoxRuleForm({
    super.key,
    this.draft,
    this.outbounds = const [],
    this.ruleSets = const [],
  });

  @override
  State<SingBoxRuleForm> createState() => _SingBoxRuleFormState();
}

class _SingBoxRuleFormState extends State<SingBoxRuleForm> {
  late SingBoxRuleDraft _draft =
      widget.draft ??
      (
        type: 'domain_suffix',
        value: '',
        action: 'route',
        outbound: widget.outbounds.firstOrNull ?? '',
      );
  bool _attempted = false;

  void _update(SingBoxRuleDraft draft) => setState(() => _draft = draft);

  SingBoxRuleDraft get _effective {
    if (_draft.action != 'route' || _draft.outbound.isNotEmpty) return _draft;
    return (
      type: _draft.type,
      value: _draft.value,
      action: _draft.action,
      outbound: widget.outbounds.firstOrNull ?? '',
    );
  }

  void _submit() {
    final rule = singBoxRuleOf(_effective);
    if (rule == null) {
      setState(() => _attempted = true);
      return;
    }
    Navigator.of(context).pop(rule);
  }

  Widget _buildValue(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final ruleSets = {
      ...widget.ruleSets,
      ...splitSingBoxValues(_draft.value),
    }.toList();
    if (_draft.type == 'rule_set' && ruleSets.isNotEmpty) {
      final selected = splitSingBoxValues(_draft.value).firstOrNull;
      return ListItem<String?>.options(
        title: Text(appLocalizations.content),
        options: [null, ...ruleSets],
        value: selected,
        textBuilder: (tag) => tag ?? appLocalizations.none,
        onChanged: (tag) => _update((
          type: _draft.type,
          value: tag ?? '',
          action: _draft.action,
          outbound: _draft.outbound,
        )),
      );
    }
    return ListItem.input(
      title: Text(appLocalizations.content),
      trailing: valueText(
        context,
        _draft.value.isEmpty ? appLocalizations.required : _draft.value,
      ),
      dialogTitle: appLocalizations.content,
      value: _draft.value,
      keyboardType: TextInputType.url,
      onChanged: (value) {
        if (value == null) return;
        _update((
          type: _draft.type,
          value: value.trim(),
          action: _draft.action,
          outbound: _draft.outbound,
        ));
      },
    );
  }

  Widget _buildOutbound(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final outbounds = {
      ...widget.outbounds,
      if (_draft.outbound.isNotEmpty) _draft.outbound,
    }.toList();
    if (outbounds.isEmpty) {
      return ListItem.input(
        title: Text(appLocalizations.outbound),
        trailing: valueText(
          context,
          _draft.outbound.isEmpty ? appLocalizations.required : _draft.outbound,
        ),
        dialogTitle: appLocalizations.outbound,
        value: _draft.outbound,
        keyboardType: TextInputType.url,
        onChanged: (value) {
          if (value == null) return;
          _update((
            type: _draft.type,
            value: _draft.value,
            action: _draft.action,
            outbound: value.trim(),
          ));
        },
      );
    }
    return ListItem<String>.options(
      title: Text(appLocalizations.outbound),
      options: outbounds,
      value: _draft.outbound.isEmpty ? outbounds.first : _draft.outbound,
      textBuilder: (tag) => tag,
      onChanged: (tag) => _update((
        type: _draft.type,
        value: _draft.value,
        action: _draft.action,
        outbound: tag,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final invalid = _attempted && singBoxRuleOf(_effective) == null;
    return FormPage(
      title: widget.draft == null
          ? appLocalizations.add
          : appLocalizations.edit,
      onSave: _submit,
      error: invalid
          ? appLocalizations.emptyTip(appLocalizations.content)
          : null,
      children: [
        generateSection(
          items: [
            ListItem<String>.options(
              title: Text(appLocalizations.matchType),
              options: singBoxRuleTypes,
              value: _draft.type,
              textBuilder: (type) => type,
              onChanged: (type) => _update((
                type: type,
                value: _draft.value,
                action: _draft.action,
                outbound: _draft.outbound,
              )),
            ),
            if (_draft.type != 'ip_is_private') _buildValue(context),
          ],
        ),
        generateSection(
          last: true,
          items: [
            ListItem<String>.options(
              title: Text(appLocalizations.action),
              options: singBoxRuleActions,
              value: _draft.action,
              textBuilder: (action) => action,
              onChanged: (action) => _update((
                type: _draft.type,
                value: _draft.value,
                action: action,
                outbound: _draft.outbound,
              )),
            ),
            if (_draft.action == 'route') _buildOutbound(context),
          ],
        ),
      ],
    );
  }
}
