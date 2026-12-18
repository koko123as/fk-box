import 'dart:async';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/core/singbox/tailscale.dart'
    show TailnetTargets, tailnetEndpointTag;
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/features/form/form.dart';
import 'package:mew_box/l10n/l10n.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/views/dashboard/widgets/tailnet_hero.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tailscale_devices.dart';

part 'tailscale_status.dart';

/// Writes [edit] once the user agrees to what it does to a node the running
/// config has, then has the current profile applied again.
Future<void> _updateTailscale(
  WidgetRef ref,
  TailscaleSettings Function(TailscaleSettings) edit,
) async {
  final context = ref.context;
  final l = context.appLocalizations;
  final original = ref.read(tailscaleSettingProvider);
  final next = edit(original);
  if (next == original) return;
  if (ref.read(isStartProvider) && ref.read(tailnetManagedProvider)) {
    final state = ref.read(tailnetStatusProvider).current?.state;
    final disabling = !next.enable;
    final joining =
        state == MeshState.needsLogin ||
        state == MeshState.needsApproval ||
        state == MeshState.starting;
    final text = disabling
        ? l.tailnetStopTip
        : [
            if (joining)
              l.tailnetJoinAgain
            else if (state == MeshState.running)
              l.tailnetReconnectTip
            else
              l.tailnetMayInterrupt,
            if (original.registration != next.registration && !joining)
              l.tailnetSignInAgain,
          ].join(' ');
    final confirmed = await dialogs.showMessage(
      context: context,
      title: disabling ? l.tailnetTurnOff : l.tailnetChange,
      message: TextSpan(text: text),
      confirmText: disabling
          ? l.turnOff
          : state == MeshState.running
          ? l.tailnetReconnect
          : l.save,
      destructive: disabling,
    );
    if (confirmed != true ||
        !context.mounted ||
        ref.read(tailscaleSettingProvider) != original) {
      return;
    }
  }
  ref.read(tailscaleSettingProvider.notifier).value = next;
  if (ref.read(currentProfileIdProvider) != null) {
    ref.read(setupActionProvider.notifier).applyProfileDebounce(silence: true);
  }
}

ConfigToggleItem _tailscaleToggle({
  Widget? leading,
  required ConfigLabel title,
  required bool Function(TailscaleSettings state) select,
  required TailscaleSettings Function(TailscaleSettings state, bool value)
  update,
}) {
  return ConfigToggleItem(
    leading: leading,
    title: title,
    selector: tailscaleSettingProvider.select(select),
    onChanged: (ref, value) =>
        _updateTailscale(ref, (state) => update(state, value)),
  );
}

/// The Core refuses the whole config for any other scheme.
String? validateControlUrl(String? value, AppLocalizations appLocalizations) {
  final uri = Uri.tryParse(value ?? '');
  return uri != null &&
          (uri.isScheme('http') || uri.isScheme('https')) &&
          uri.host.isNotEmpty
      ? null
      : appLocalizations.urlTip(appLocalizations.controlServer);
}

String? validateCidr(String? value, AppLocalizations appLocalizations) {
  final parts = (value ?? '').trim().split('/');
  final ip = parts.length == 2 ? InternetAddress.tryParse(parts.first) : null;
  final bits = parts.length == 2 ? int.tryParse(parts.last) : null;
  final max = ip?.type == InternetAddressType.IPv6 ? 128 : 32;
  return ip != null && bits != null && bits >= 0 && bits <= max
      ? null
      : appLocalizations.invalidCidr;
}

class TailscaleEntry extends ConsumerWidget {
  const TailscaleEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(tailnetPhaseProvider);
    return ListItem.open(
      title: Text(context.appLocalizations.tailscale),
      subtitle: Text(phase.label),
      leading: const GlyphIcon(AppGlyphs.computer),
      widget: const TailscaleView(),
    );
  }
}

class TailscaleView extends StatelessWidget {
  const TailscaleView({super.key, this.isAndroid});

  final bool? isAndroid;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.tailnetSettings,
      body: ListView(
        padding: context.listInsets.page(
          top: context.sectionsTopPadding,
          bottom: context.listInsets.margin + context.bottomInset,
        ),
        children: [
          Consumer(
            builder: (context, ref, _) {
              final tun = (isAndroid ?? system.isAndroid)
                  ? ref.watch(vpnSettingProvider.select((s) => s.enable))
                  : ref.watch(
                      patchClashConfigProvider.select((s) => s.tun.enable),
                    );
              final owned = ref.watch(tailnetProfileOwnedProvider);
              return generateSection(
                footer: owned
                    ? l.tailnetProfileOwned
                    : tun
                    ? null
                    : l.meshTunOffNote,
                items: [
                  _tailscaleToggle(
                    leading: const GlyphIcon(AppGlyphs.computer),
                    title: (l) => l.enableTailscale,
                    select: (s) => s.enable,
                    update: (s, value) => s.copyWith(enable: value),
                  ),
                  if (ref.watch(tailnetLiveProvider)) const _StatusItem(),
                ],
              );
            },
          ),
          const _TailnetProxy(),
          generateSection(
            title: l.tailnetThisDevice,
            items: [
              const _ServerOrName(hostname: true),
              _tailscaleToggle(
                title: (l) => l.ephemeralDevice,
                select: (s) => s.ephemeral,
                update: (s, value) => s.copyWith(ephemeral: value),
              ),
            ],
          ),
          generateSection(
            title: l.tailnetRouting,
            footer: l.advertiseRoutesNote,
            items: [
              _tailscaleToggle(
                title: (l) => l.acceptSubnetRoutes,
                select: (s) => s.acceptRoutes,
                update: (s, value) => s.copyWith(acceptRoutes: value),
              ),
              _tailscaleToggle(
                title: (l) => l.exitNodeLanAccess,
                select: (s) => s.exitNodeAllowLanAccess,
                update: (s, value) => s.copyWith(exitNodeAllowLanAccess: value),
              ),
              ConfigListEditItem(
                title: (l) => l.advertiseRoutes,
                itemValidator: validateCidr,
                selector: tailscaleSettingProvider.select(
                  (s) => s.advertiseRoutes,
                ),
                onChanged: (ref, value) => _updateTailscale(
                  ref,
                  (s) => s.copyWith(
                    advertiseRoutes: [
                      for (final route in value)
                        if (route.trim().isNotEmpty) route.trim(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          generateSection(
            title: l.signIn,
            items: const [_ServerOrName(hostname: false), _AuthKeyItem()],
          ),
          const _SignOutSection(),
        ],
      ),
    );
  }
}

class _StatusItem extends ConsumerWidget {
  const _StatusItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(tailnetPhaseProvider);
    final color = switch (phase) {
      TailnetPhase.needsLogin ||
      TailnetPhase.needsApproval => context.colorScheme.warning,
      TailnetPhase.failed => context.colorScheme.error,
      _ => null,
    };
    return ListItem.open(
      title: Text(context.appLocalizations.status),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            phase.label,
            style: context.listValueStyle.copyWith(color: color),
          ),
          const GlyphIcon(AppGlyphs.chevronForward),
        ],
      ),
      widget: const TailnetView(fromSettings: true),
    );
  }
}

class _TailnetProxy extends ConsumerWidget {
  const _TailnetProxy();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final profile = ref.watch(currentProfileProvider);
    final name = ref.watch(
      tailscaleSettingProvider.select((s) => s.detourOf(profile?.id)),
    );
    final data = name == null
        ? null
        : ref.watch(tailnetTargetsProvider(profile!.id));
    final missing = name != null && data?.value?.contains(name) == false;
    final style = context.listValueStyle.copyWith(
      color: missing ? context.colorScheme.error : null,
    );
    final label = TooltipLabel(name ?? l.direct, style: style, maxLines: 1);
    final row = ListItem(
      title: Text(l.tailnetProxy),
      onTap: profile == null ? null : () => _choose(ref, profile),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: label),
          const GlyphIcon(AppGlyphs.chevronForward),
        ],
      ),
    );
    return generateSection(
      footer: profile == null
          ? l.tailnetProxyNoProfile
          : l.tailnetProxyNote(profile.realLabel),
      items: [profile == null ? Opacity(opacity: 0.38, child: row) : row],
    );
  }

  Future<void> _choose(WidgetRef ref, Profile profile) async {
    final context = ref.context;
    final l = context.appLocalizations;
    final id = profile.id;
    final name = ref.read(tailscaleSettingProvider).detourOf(id) ?? '';
    final targets = tailnetTargetsProvider(id);
    if (ref.read(targets).hasError) ref.invalidate(targets);
    final hold = ref.listenManual(targets, (_, _) {});
    final selected = ref.listenManual(
      currentProfileIdProvider,
      (_, _) => hold.close(),
    );
    try {
      final choice = await showNestedSheet<String>(
        context,
        builder: (context) => Consumer(
          builder: (_, ref, _) {
            final data = ref.watch(targets);
            final names = data.value;
            return SelectionSheet<String>(
              title: l.tailnetProxy,
              loadingStatus: data.isLoading
                  ? const NullStatus(
                      illustration: NullStatusIllustration.proxies,
                    )
                  : null,
              sections: [
                SelectionSection(
                  items: const [''],
                  subtitleBuilder: (_, _) => data.hasError ? l.error : null,
                ),
                if (names != null)
                  for (final (label, items) in [
                    (l.proxyGroup, names.groups),
                    (l.proxies, names.nodes),
                  ])
                    SelectionSection(
                      label: label,
                      items: items.keys.toList(),
                      subtitleBuilder: (_, key) => items[key],
                    ),
              ],
              labelBuilder: (value) => value.isEmpty ? l.direct : value,
              selectedOf: (_) => name,
              onSelected: Navigator.of(context).pop,
            );
          },
        ),
      );
      if (choice == null || choice == name || hold.closed || !context.mounted) {
        return;
      }
      await _updateTailscale(
        ref,
        (s) => s.withDetour(id, choice.isEmpty ? null : choice),
      );
    } finally {
      hold.close();
      selected.close();
    }
  }
}

class _ServerOrName extends ConsumerWidget {
  const _ServerOrName({required this.hostname});

  final bool hostname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    String select(TailscaleSettings s) => hostname ? s.hostname : s.controlUrl;
    final value = ref.watch(tailscaleSettingProvider.select(select));
    final title = hostname ? l.deviceName : l.controlServer;
    final name = hostname
        ? ref.watch(tailnetDefaultHostnameProvider).value
        : null;
    final hint = !hostname
        ? l.optionalUsesOfficialControl
        : name == null || name.isEmpty
        ? l.optional
        : l.optionalUsesNamed(name);
    final empty = hostname
        ? (name == null || name.isEmpty ? l.optional : name)
        : l.tailnetOfficial;
    return ListItem.input(
      title: Text(title),
      trailing: Text(
        value.isEmpty ? empty : value,
        style: context.listValueStyle,
      ),
      dialogTitle: title,
      value: value,
      hintText: hint,
      keyboardType: hostname ? null : TextInputType.url,
      validator: (text) {
        final input = text?.trim() ?? '';
        if (input.isEmpty) return null;
        return hostname ? validateHost(input, l) : validateControlUrl(input, l);
      },
      onChanged: (input) {
        if (input == null ||
            !context.mounted ||
            select(ref.read(tailscaleSettingProvider)) != value) {
          return;
        }
        final text = input.trim();
        unawaited(
          _updateTailscale(
            ref,
            (s) => hostname
                ? s.copyWith(hostname: text)
                : s.copyWith(controlUrl: text),
          ),
        );
      },
    );
  }
}

class _SignOutSection extends ConsumerWidget {
  const _SignOutSection();

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l = context.appLocalizations;
    final status = ref.read(tailnetStatusProvider).current;
    if (status == null || status.state != MeshState.running) return;
    final settings = ref.read(tailscaleSettingProvider);
    final retiresKey =
        status.endpoint == tailnetEndpointTag &&
        settings.authKey.isNotEmpty &&
        !settings.ephemeral;
    final confirmed = await dialogs.showMessage(
      context: context,
      title: l.signOut,
      message: TextSpan(
        text: [
          l.signOutTailscaleTip,
          if (retiresKey) l.signOutAuthKeyTip,
        ].join('\n\n'),
      ),
      confirmText: l.signOut,
      destructive: true,
    );
    final latest = ref.read(tailnetStatusProvider).current;
    if (confirmed != true ||
        !context.mounted ||
        latest?.state != MeshState.running ||
        latest?.endpoint != status.endpoint) {
      return;
    }
    try {
      await ref.read(coreHandlerProvider).api.logoutTailnet(status.endpoint);
    } catch (error) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    if (!ref.watch(tailnetEnabledProvider) ||
        ref.watch(tailnetStatusProvider.select((v) => v.current?.state)) !=
            MeshState.running) {
      return const SizedBox.shrink();
    }
    return generateSection(
      last: true,
      items: [
        ListItem(
          title: Text(
            l.signOut,
            style: TextStyle(color: context.colorScheme.error),
          ),
          onTap: () => unawaited(_signOut(context, ref)),
        ),
      ],
    );
  }
}

class _AuthKeyItem extends ConsumerWidget {
  const _AuthKeyItem();

  Future<void> _edit(BuildContext context, WidgetRef ref, String value) async {
    final result = await dialogs.showCommonDialog<String>(
      child: InputDialog(
        title: context.appLocalizations.authKey,
        value: value,
        hintText: context.appLocalizations.optional,
        obscureText: true,
      ),
    );
    if (result == null ||
        !context.mounted ||
        ref.read(tailscaleSettingProvider).authKey != value) {
      return;
    }
    await _updateTailscale(
      ref,
      (state) => state.copyWith(authKey: result.trim()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authKey = ref.watch(
      tailscaleSettingProvider.select((state) => state.authKey),
    );
    return ListItem(
      title: Text(context.appLocalizations.authKey),
      trailing: Text(
        authKey.isEmpty ? context.appLocalizations.tailnetBrowser : '••••••••',
        style: context.listValueStyle,
      ),
      onTap: () => unawaited(_edit(context, ref, authKey)),
    );
  }
}
