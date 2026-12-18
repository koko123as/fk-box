import 'package:flutter/foundation.dart';

/// The app's own Tailscale node, which a run gets as a `tailscale` endpoint
/// when its profile brings none.
@immutable
final class TailscaleSettings {
  final bool enable;
  final String hostname;
  final String authKey;
  final String controlUrl;
  final bool ephemeral;
  final bool acceptRoutes;

  /// An address of the exit node, which sing-box takes as well as a name.
  final String exitNode;
  final bool exitNodeAllowLanAccess;
  final List<String> advertiseRoutes;

  /// The outbound each profile has Tailscale reach its control server
  /// through, keyed by profile id.
  final Map<String, String> detours;

  const TailscaleSettings({
    this.enable = false,
    this.hostname = '',
    this.authKey = '',
    this.controlUrl = '',
    this.ephemeral = false,
    this.acceptRoutes = false,
    this.exitNode = '',
    this.exitNodeAllowLanAccess = false,
    this.advertiseRoutes = const [],
    this.detours = const {},
  });

  factory TailscaleSettings.fromJson(Map<String, Object?> json) {
    String text(String key) => switch (json[key]) {
      final String value => value,
      _ => '',
    };
    bool flag(String key) => json[key] == true;
    return TailscaleSettings(
      enable: flag('enable'),
      hostname: text('hostname'),
      authKey: text('authKey'),
      controlUrl: text('controlUrl'),
      ephemeral: flag('ephemeral'),
      acceptRoutes: flag('acceptRoutes'),
      exitNode: text('exitNode'),
      exitNodeAllowLanAccess: flag('exitNodeAllowLanAccess'),
      advertiseRoutes: [
        for (final route in json['advertiseRoutes'] as List? ?? const [])
          if (route is String && route.isNotEmpty) route,
      ],
      detours: {
        for (final MapEntry(:key, :value)
            in (json['detours'] as Map? ?? const {}).entries)
          if (key is String && value is String && value.isNotEmpty) key: value,
      },
    );
  }

  Map<String, Object?> toJson() => {
    'enable': enable,
    'hostname': hostname,
    'authKey': authKey,
    'controlUrl': controlUrl,
    'ephemeral': ephemeral,
    'acceptRoutes': acceptRoutes,
    'exitNode': exitNode,
    'exitNodeAllowLanAccess': exitNodeAllowLanAccess,
    'advertiseRoutes': advertiseRoutes,
    'detours': detours,
  };

  TailscaleSettings copyWith({
    bool? enable,
    String? hostname,
    String? authKey,
    String? controlUrl,
    bool? ephemeral,
    bool? acceptRoutes,
    String? exitNode,
    bool? exitNodeAllowLanAccess,
    List<String>? advertiseRoutes,
    Map<String, String>? detours,
  }) => TailscaleSettings(
    enable: enable ?? this.enable,
    hostname: hostname ?? this.hostname,
    authKey: authKey ?? this.authKey,
    controlUrl: controlUrl ?? this.controlUrl,
    ephemeral: ephemeral ?? this.ephemeral,
    acceptRoutes: acceptRoutes ?? this.acceptRoutes,
    exitNode: exitNode ?? this.exitNode,
    exitNodeAllowLanAccess:
        exitNodeAllowLanAccess ?? this.exitNodeAllowLanAccess,
    advertiseRoutes: advertiseRoutes ?? this.advertiseRoutes,
    detours: detours ?? this.detours,
  );

  /// [detour] for [profileId], or none when null.
  TailscaleSettings withDetour(int profileId, String? detour) => copyWith(
    detours: {
      for (final entry in detours.entries)
        if (entry.key != '$profileId') entry.key: entry.value,
      if (detour != null && detour.isNotEmpty) '$profileId': detour,
    },
  );

  String? detourOf(int? profileId) =>
      profileId == null ? null : detours['$profileId'];

  /// What decides which node joins: changing any of it may sign in anew.
  (String, String, bool) get registration => (controlUrl, authKey, ephemeral);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TailscaleSettings &&
          other.enable == enable &&
          other.hostname == hostname &&
          other.authKey == authKey &&
          other.controlUrl == controlUrl &&
          other.ephemeral == ephemeral &&
          other.acceptRoutes == acceptRoutes &&
          other.exitNode == exitNode &&
          other.exitNodeAllowLanAccess == exitNodeAllowLanAccess &&
          listEquals(other.advertiseRoutes, advertiseRoutes) &&
          mapEquals(other.detours, detours);

  @override
  int get hashCode => Object.hash(
    enable,
    hostname,
    authKey,
    controlUrl,
    ephemeral,
    acceptRoutes,
    exitNode,
    exitNodeAllowLanAccess,
    Object.hashAll(advertiseRoutes),
    Object.hashAllUnordered(
      detours.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() =>
      'TailscaleSettings(enable: $enable, hostname: $hostname, '
      'controlUrl: $controlUrl, ephemeral: $ephemeral, '
      'acceptRoutes: $acceptRoutes, exitNode: $exitNode, '
      'exitNodeAllowLanAccess: $exitNodeAllowLanAccess, '
      'advertiseRoutes: $advertiseRoutes, detours: $detours)';
}
