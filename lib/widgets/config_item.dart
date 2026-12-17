import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/ui/list_item.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/misc.dart' show ProviderListenable;

export 'package:riverpod/misc.dart' show ProviderListenable;

typedef ConfigLabel = String Function(AppLocalizations appLocalizations);

typedef ConfigWriter<T> = void Function(WidgetRef ref, T value);

typedef ConfigValidator =
    String? Function(String? value, AppLocalizations appLocalizations);

final _domainLabel = RegExp(
  r'^[A-Za-z0-9_]([A-Za-z0-9_-]{0,61}[A-Za-z0-9_])?$',
);

bool _isIpv6(String value) =>
    InternetAddress.tryParse(value)?.type == InternetAddressType.IPv6;

bool _isHost(String value) => value.contains(':')
    ? _isIpv6(value)
    : value.length <= 253 && value.split('.').every(_domainLabel.hasMatch);

String? validateHost(String? value, AppLocalizations appLocalizations) {
  return _isHost(value ?? '') ? null : appLocalizations.invalidHostContent;
}

abstract class _ConfigItem<T> extends ConsumerWidget {
  const _ConfigItem({
    super.key,
    required this.selector,
    required this.title,
    required this.onChanged,
    this.subtitle,
    this.leading,
    this.minHeight,
  });

  final ProviderListenable<T> selector;
  final ConfigLabel title;
  final ConfigLabel? subtitle;
  final ConfigWriter<T> onChanged;
  final Widget? leading;
  final double? minHeight;

  Widget buildItem(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations appLocalizations,
    T value,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    return buildItem(context, ref, appLocalizations, ref.watch(selector));
  }

  Widget? buildSubtitle(AppLocalizations appLocalizations) {
    final subtitle = this.subtitle;
    return subtitle == null ? null : Text(subtitle(appLocalizations));
  }
}

class ConfigToggleItem extends _ConfigItem<bool> {
  const ConfigToggleItem({
    super.key,
    required super.selector,
    required super.title,
    required super.onChanged,
    super.leading,
    super.minHeight,
    this.enabled = true,
  });

  final bool enabled;

  @override
  Widget buildItem(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations appLocalizations,
    bool value,
  ) {
    return ListItem.toggle(
      leading: leading,
      minTileHeight: minHeight,
      title: Text(title(appLocalizations)),
      value: value,
      onChanged: enabled ? (value) => onChanged(ref, value) : null,
    );
  }
}

class ConfigOptionsItem<T> extends _ConfigItem<T> {
  const ConfigOptionsItem({
    super.key,
    required super.selector,
    required super.title,
    required super.onChanged,
    required this.options,
    required this.textBuilder,
    this.available,
    super.subtitle,
    super.leading,
    super.minHeight,
  });

  final List<T> options;
  final String Function(T value) textBuilder;

  /// Hides the options it rejects, except the one in use.
  final ProviderListenable<bool Function(T option)>? available;

  @override
  Widget buildItem(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations appLocalizations,
    T value,
  ) {
    final available = this.available;
    final isAvailable = available == null ? null : ref.watch(available);
    return ListItem<T>.options(
      leading: leading,
      minTileHeight: minHeight,
      title: Text(title(appLocalizations)),
      subtitle: buildSubtitle(appLocalizations),
      options: isAvailable == null
          ? options
          : [
              for (final option in options)
                if (option == value || isAvailable(option)) option,
            ],
      value: value,
      textBuilder: textBuilder,
      onChanged: (value) => onChanged(ref, value),
    );
  }
}

class ConfigTextItem extends _ConfigItem<String> {
  const ConfigTextItem({
    super.key,
    required super.selector,
    required super.title,
    required super.onChanged,
    this.maxLength,
    this.keyboardType,
    this.validator,
    this.normalize,
    this.allowEmpty = false,
    this.emptyText,
    super.leading,
  });

  final int? maxLength;
  final TextInputType? keyboardType;
  final ConfigValidator? validator;
  final String Function(String value)? normalize;
  final bool allowEmpty;
  final String? emptyText;

  String? _normalize(String? value) {
    if (value == null) {
      return null;
    }
    return normalize?.call(value) ?? value;
  }

  @override
  Widget buildItem(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations appLocalizations,
    String value,
  ) {
    final label = title(appLocalizations);
    final validator = this.validator;
    final shown = value.isEmpty ? emptyText : value;
    return ListItem.input(
      leading: leading,
      title: Text(label),
      subtitle: shown == null ? null : Text(shown),
      dialogTitle: label,
      value: value,
      hintText: emptyText,
      maxLength: maxLength,
      keyboardType: keyboardType,
      validator: (text) {
        final normalized = _normalize(text);
        if (normalized == null || normalized.isEmpty) {
          return allowEmpty ? null : appLocalizations.emptyTip(label);
        }
        return validator?.call(normalized, appLocalizations);
      },
      onChanged: (text) {
        final normalized = _normalize(text);
        if (normalized == null || normalized == value) {
          return;
        }
        onChanged(ref, normalized);
      },
    );
  }
}
