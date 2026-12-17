import 'dart:async';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/ui/icons/icons.dart';
import 'package:mew_box/views/dashboard/widgets/tailnet_hero.dart';
import 'package:mew_box/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tailscale_devices.dart';

part 'tailscale_status.dart';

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
  const TailscaleView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: context.appLocalizations.tailnetSettings,
      body: ListView(
        padding: context.listInsets.page(
          top: context.sectionsTopPadding,
          bottom: context.listInsets.margin + context.bottomInset,
        ),
        children: [
          generateSection(items: const [_StatusItem()]),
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

class _SignOutSection extends ConsumerWidget {
  const _SignOutSection();

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l = context.appLocalizations;
    final status = ref.read(tailnetStatusProvider).current;
    if (status == null || status.state != MeshState.running) return;
    final confirmed = await dialogs.showMessage(
      context: context,
      title: l.signOut,
      message: TextSpan(text: l.signOutTailscaleTip),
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
      await ref
          .read(coreHandlerProvider)
          .api
          .logoutTailnet(status.endpoint);
    } catch (error) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    if (ref.watch(tailnetStatusProvider.select((v) => v.current?.state)) !=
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
