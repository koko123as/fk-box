import 'dart:async';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/core/singbox/platform.dart';
import 'package:mew_box/core/singbox/tailscale.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/plugins/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'action.dart';
import 'app.dart';
import 'config.dart';
import 'core.dart';
import 'state.dart';

part 'generated/tailnet.g.dart';

final tailnetEndpointsProvider = Provider<List<String>>((ref) {
  final backend = singBoxBackend;
  final changes = backend.clashModesChanged.listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
  return backend.tailscaleEndpoints;
});

/// Only libbox's CommandClient reports Tailscale.
final tailnetSupportedProvider = Provider<bool>((_) => system.isAndroid);

/// Tailscale the app's own settings turn on, or a profile's endpoint brings.
@riverpod
bool tailnetEnabled(Ref ref) {
  return ref.watch(tailnetSupportedProvider) &&
      (ref.watch(tailscaleSettingProvider.select((s) => s.enable)) ||
          ref.watch(tailnetEndpointsProvider).isNotEmpty);
}

/// The running config has a tailscale endpoint of its own, which the app's
/// settings leave alone.
final tailnetProfileOwnedProvider = Provider<bool>((ref) {
  final endpoints = ref.watch(tailnetEndpointsProvider);
  return endpoints.isNotEmpty && !endpoints.contains(tailnetEndpointTag);
});

/// The running config has the node the app's settings describe.
final tailnetManagedProvider = Provider<bool>(
  (ref) => ref.watch(tailnetEndpointsProvider).contains(tailnetEndpointTag),
);

/// The name sing-box gives the node when the settings leave it empty.
final tailnetDefaultHostnameProvider = FutureProvider<String>((_) async {
  final names = await app?.getDeviceNames() ?? const <String>[];
  return names.firstOrNull ?? '';
});

/// The groups and nodes [profileId]'s run can reach the control server
/// through.
final tailnetTargetsProvider = FutureProvider.autoDispose
    .family<TailnetProxies, int>(
      (ref, profileId) =>
          ref.read(profilesActionProvider.notifier).tailnetTargets(profileId),
    );

extension TailnetSnapshot on AsyncValue<MeshStatus?> {
  MeshStatus? get current => isLoading || hasError ? null : value;
}

@riverpod
Stream<MeshStatus?> tailnetStatus(Ref ref) {
  if (!ref.watch(tailnetEnabledProvider) ||
      !ref.watch(isStartProvider) ||
      ref.watch(coreStatusProvider) != CoreStatus.connected) {
    return Stream.value(null);
  }
  final endpoint = ref.watch(tailnetEndpointsProvider).firstOrNull;
  if (endpoint == null) return Stream.value(null);
  return ref
      .watch(coreHandlerProvider)
      .api
      .watchTailnets()
      .map(
        (all) =>
            all.where((s) => s.endpoint == endpoint).firstOrNull ??
            all.firstOrNull,
      );
}

const _linkTimeout = Duration(seconds: 30);

@Riverpod(keepAlive: true)
class TailnetSignIn extends _$TailnetSignIn {
  @override
  bool build() => false;

  Future<void> signIn() async {
    if (state ||
        ref.read(tailnetStatusProvider).current?.state !=
            MeshState.needsLogin) {
      return;
    }
    state = true;
    final ready = Completer<String?>();
    late final ProviderSubscription<AsyncValue<MeshStatus?>> watch;
    late final Timer timeout;
    void stop() {
      timeout.cancel();
      if (watch.closed) return;
      watch.close();
      if (!ready.isCompleted) ready.complete(null);
      if (ref.mounted) state = false;
    }

    watch = ref.listen(tailnetStatusProvider, (_, next) {
      final status = next.current;
      if (status == null || status.state != MeshState.needsLogin) {
        stop();
      } else if (!ready.isCompleted && status.loginUrl.isNotEmpty) {
        ready.complete(status.loginUrl);
      }
    });
    timeout = Timer(_linkTimeout, stop);
    final unregister = ref.onDispose(() {
      timeout.cancel();
      if (!ready.isCompleted) ready.complete(null);
    });
    try {
      final shown = watch.read().current?.loginUrl ?? '';
      if (shown.isNotEmpty && !ready.isCompleted) ready.complete(shown);
      final url = await ready.future;
      timeout.cancel();
      if (watch.closed ||
          url == null ||
          url.isEmpty ||
          watch.read().current?.loginUrl != url) {
        return;
      }
      if (!url.startsWith(RegExp('https?://'))) {
        final l = currentAppLocalizations;
        final confirmed = await dialogs.showMessage(
          message: TextSpan(text: url),
          title: l.externalLink,
          confirmText: l.go,
        );
        if (confirmed != true ||
            !ref.mounted ||
            watch.closed ||
            watch.read().current?.loginUrl != url) {
          return;
        }
      }
      await launchUrl(Uri.parse(url));
    } catch (error) {
      if (ref.mounted && !watch.closed) {
        dialogs.showBanner(
          userFacingErrorMessage(error, currentAppLocalizations),
          level: BannerLevel.error,
        );
      }
    } finally {
      unregister();
      stop();
    }
  }
}

@Riverpod(keepAlive: true)
class TailnetExit extends _$TailnetExit {
  @override
  String? build() => null;

  Future<void> select(MeshStatus status, MeshPeer? peer) async {
    if (state != null) return;
    state = peer?.name ?? '';
    try {
      await ref
          .read(coreHandlerProvider)
          .api
          .setExitNode(status.endpoint, peer?.id ?? '');
      if (ref.mounted && status.endpoint == tailnetEndpointTag) {
        ref
            .read(tailscaleSettingProvider.notifier)
            .update((s) => s.copyWith(exitNode: peer?.addrs.firstOrNull ?? ''));
      }
    } catch (error) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

@riverpod
TailnetPhase tailnetPhase(Ref ref) {
  if (!ref.watch(tailnetEnabledProvider)) {
    return TailnetPhase.off;
  }
  if (!ref.watch(isStartProvider)) {
    return TailnetPhase.idle;
  }
  final status = ref.watch(tailnetStatusProvider);
  if (status.hasError) return TailnetPhase.failed;
  return switch (status.current?.state) {
    null || MeshState.starting || MeshState.stopped => TailnetPhase.connecting,
    MeshState.needsLogin => TailnetPhase.needsLogin,
    MeshState.needsApproval => TailnetPhase.needsApproval,
    MeshState.running => TailnetPhase.connected,
    MeshState.failed => TailnetPhase.failed,
  };
}

@riverpod
bool tailnetLive(Ref ref) {
  final phase = ref.watch(tailnetPhaseProvider);
  return phase != TailnetPhase.off &&
      phase != TailnetPhase.idle &&
      ref.watch(heldCoreStatusProvider) != CoreStatus.disconnected;
}
